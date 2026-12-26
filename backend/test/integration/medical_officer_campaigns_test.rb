require "test_helper"
require_relative "../support/medical_officer_test_data"

# FR-37 / FR-38 / FR-39 / AC-18 / AC-19: SMS call-up campaigns through the SIMULATED gateway.
class MedicalOfficerCampaignsTest < ActionDispatch::IntegrationTest
  include MedicalOfficerTestData

  BASE = "/api/v1/medical_officer/campaigns".freeze
  MESSAGE = "Urgent: O- blood is needed at the blood bank. Please visit this week. Reply YES to confirm.".freeze

  setup { @headers = auth(officer) }

  # A donor who passes every candidate rule. The phone ends in `last` (9 = first attempt fails).
  def candidate(name, last: 1, group: "O-", **attrs)
    @n = (@n || 0) + 1
    Donor.create!({ full_name: name, phone: format("0714%05d%d", @n, last), blood_group: group, district: "Colombo",
                    date_of_birth: "1990-03-03", sex: "female", status: "active",
                    sms_consent: true, consent_source: "staff_form", consent_at: 1.year.ago }.merge(attrs))
  end

  def create_campaign(donors, **params)
    post BASE, params: { blood_group: "O-", donor_ids: donors.map(&:id), message: MESSAGE }.merge(params),
               headers: @headers, as: :json
  end

  def campaign
    SmsCampaign.find(json["campaign"]["id"])
  end

  test "other roles are refused (403)" do
    get BASE, headers: auth(users(:technician))
    assert_response :forbidden
  end

  test "create makes a draft with ONE queued message per donor, nothing sent yet" do
    a = candidate("Ama")
    b = candidate("Bimal")
    create_campaign([a, b, a]) # the same donor twice is kept once
    assert_response :created

    c = campaign
    assert_equal ["draft", 2, "call_up", "O-"], [c.status, c.target_count, c.campaign_type, c.blood_group]
    assert_equal rule_sets(:active).id, c.rule_set_id, "the rule set that chose the donors is kept (FR-36)"
    assert_equal %w[queued queued], c.sms_logs.order(:id).pluck(:status)
    assert_equal [0, 0], c.sms_logs.pluck(:attempts)
    assert_equal "campaign.created", last_audit.action
  end

  test "donors who are no longer candidates are skipped, never queued (server recheck)" do
    ok = candidate("Still OK")
    gone = candidate("Opted out", do_not_contact: true, opted_out_at: 1.day.ago)
    other_group = candidate("A plus", group: "A+")
    create_campaign([ok, gone, other_group])
    assert_response :created
    assert_equal 2, json["skipped"]
    assert_equal [ok.id], campaign.sms_logs.pluck(:donor_id)
  end

  test "nothing to send, no blood group or a sensitive message is refused (422)" do
    gone = candidate("Opted out", sms_consent: false, consent_source: nil, consent_at: nil)
    create_campaign([gone])
    assert_response :unprocessable_content
    assert_match "can be contacted", json["error"]

    ok = candidate("Fine")
    create_campaign([ok], blood_group: "")
    assert_response :unprocessable_content

    create_campaign([ok], message: "Your screening result is ready")
    assert_response :unprocessable_content
    assert_match "screening", json["errors"]["message_template"].join
    assert_equal 0, SmsCampaign.count, "a refused campaign leaves nothing behind"
  end

  test "no active rule set: no campaign (fail closed, AC-18)" do
    ok = candidate("Anyone")
    rule_sets(:active).update_column(:status, "retired")
    create_campaign([ok])
    assert_response :unprocessable_content
    assert_equal 0, SmsLog.count
  end

  test "deliver approves and sends through the simulated gateway; a phone ending in 9 fails first" do
    good = candidate("Good line", last: 1)
    busy = candidate("Busy line", last: 9)
    create_campaign([good, busy])
    c = campaign

    post "#{BASE}/#{c.id}/deliver", headers: @headers
    assert_response :success
    assert_equal({ "delivered" => 1, "failed" => 1 }, json["result"])
    c.reload
    assert_equal ["completed", officer.id], [c.status, c.approved_by]
    assert_equal "Simulated", json["campaign"]["gateway"]
    assert_equal "campaign.sent", last_audit.action
    assert_equal [1, 1], [c.sms_logs.find_by(donor: good).attempts, c.sms_logs.find_by(donor: busy).attempts]
  end

  test "retry sends FAILED messages only, on the same log (idempotent, FR-39)" do
    good = candidate("Good line", last: 1)
    busy = candidate("Busy line", last: 9)
    create_campaign([good, busy])
    c = campaign
    post "#{BASE}/#{c.id}/deliver", headers: @headers

    post "#{BASE}/#{c.id}/retry_failed", headers: @headers
    assert_response :success
    assert_equal({ "delivered" => 1 }, json["result"])
    assert_equal 2, c.sms_logs.count, "still one message per donor"
    assert_equal [1, 2], [c.sms_logs.find_by(donor: good).attempts, c.sms_logs.find_by(donor: busy).attempts]

    post "#{BASE}/#{c.id}/retry_failed", headers: @headers
    assert_response :unprocessable_content
    assert_match "no failed messages", json["error"]

    post "#{BASE}/#{c.id}/deliver", headers: @headers
    assert_response :unprocessable_content
    assert_match "already been sent", json["error"]
  end

  test "consent is checked again at send time: opted out or deferred since the list = suppressed" do
    a = candidate("Opts out later")
    b = candidate("Deferred later")
    c_ok = candidate("Still fine")
    create_campaign([a, b, c_ok])
    c = campaign
    a.update!(do_not_contact: true, opted_out_at: Time.current)
    DonorDeferral.create!(donor: b, recorded_by: users(:technician).id,
                          category_code: "temporary", start_date: Date.current, end_date: Date.current + 10)

    post "#{BASE}/#{c.id}/deliver", headers: @headers
    assert_response :success
    assert_equal({ "suppressed" => 2, "delivered" => 1 }, json["result"])
    assert_equal 0, c.sms_logs.find_by(donor: a).attempts, "a suppressed message was never attempted"
  end

  test "a failed message whose donor opts out before the retry is suppressed, not resent" do
    busy = candidate("Busy then out", last: 9)
    create_campaign([busy])
    c = campaign
    post "#{BASE}/#{c.id}/deliver", headers: @headers
    busy.update!(callup_suppressed: true)

    post "#{BASE}/#{c.id}/retry_failed", headers: @headers
    assert_equal({ "suppressed" => 1 }, json["result"])
  end

  test "cancel works on drafts only and needs a reason" do
    create_campaign([candidate("Ama")])
    c = campaign
    post "#{BASE}/#{c.id}/cancel", params: { reason: "" }, headers: @headers, as: :json
    assert_response :unprocessable_content

    post "#{BASE}/#{c.id}/cancel", params: { reason: "Stock arrived" }, headers: @headers, as: :json
    assert_response :success
    assert_equal "cancelled", c.reload.status
    post "#{BASE}/#{c.id}/deliver", headers: @headers
    assert_response :unprocessable_content
  end

  test "a reply can be recorded on a delivered message only" do
    good = candidate("Good line", last: 1)
    busy = candidate("Busy line", last: 9)
    create_campaign([good, busy])
    c = campaign
    post "#{BASE}/#{c.id}/deliver", headers: @headers
    failed_log = c.sms_logs.find_by(donor: busy)
    ok_log = c.sms_logs.find_by(donor: good)

    post "#{BASE}/#{c.id}/reply", params: { log_id: failed_log.id, response: "accepted" }, headers: @headers, as: :json
    assert_response :unprocessable_content

    post "#{BASE}/#{c.id}/reply", params: { log_id: ok_log.id, response: "accepted" }, headers: @headers, as: :json
    assert_response :success
    assert_equal %w[replied accepted], [ok_log.reload.status, ok_log.response]
    assert_nil last_audit.details["full_name"], "no donor details in the audit"

    get "#{BASE}/#{c.id}", headers: @headers
    assert_equal [1, 1, 1], json["campaign"]["counts"].values_at("replied", "failed", "accepted")
    assert_match(/\A\d{3} ••• \d{4}\z/, json["recipients"].first["phone_masked"])
    assert_nil json["recipients"].first["phone"]
  end

  test "list shows this bank's call-ups only; another bank's campaign is not found (404)" do
    create_campaign([candidate("Ama")])
    mine = campaign
    other = SmsCampaign.create!(blood_bank: institutions(:kandy_bank), campaign_type: "call_up", blood_group: "O-",
                                rule_set: rule_sets(:active), message_template: MESSAGE,
                                created_by: officer(institutions(:kandy_bank)).id)

    get BASE, headers: @headers
    assert_equal [mine.id], json["campaigns"].map { |c| c["id"] }
    get "#{BASE}/#{other.id}", headers: @headers
    assert_response :not_found
    post "#{BASE}/#{other.id}/deliver", headers: @headers
    assert_response :not_found
  end

  test "the dashboard counts this month's call-ups and replies (cancelled ones are left out)" do
    good = candidate("Good line")
    create_campaign([good])
    c = campaign
    post "#{BASE}/#{c.id}/deliver", headers: @headers
    post "#{BASE}/#{c.id}/reply", params: { log_id: c.sms_logs.first.id, response: "declined" }, headers: @headers, as: :json
    create_campaign([candidate("Another")])
    post "#{BASE}/#{campaign.id}/cancel", params: { reason: "Not needed" }, headers: @headers, as: :json

    get "/api/v1/medical_officer/dashboard", headers: @headers
    assert_equal({ "campaigns" => 1, "replied" => 1 }, json["callups_this_month"])
  end
end
