require "test_helper"
require_relative "../support/medical_officer_test_data"

# FR-36 / FR-37 / AC-18: call-up candidates. Each rule below removes a donor from the list.
class MedicalOfficerCandidatesTest < ActionDispatch::IntegrationTest
  include MedicalOfficerTestData

  setup { @headers = auth(officer) }

  # A donor who passes every rule unless a test changes one thing
  def candidate(name, group: "O-", district: "Colombo", **attrs)
    @phone = (@phone || 0) + 1
    Donor.create!({ full_name: name, phone: format("0713%06d", @phone), blood_group: group, district: district,
                    date_of_birth: "1990-03-03", sex: "male", status: "active",
                    sms_consent: true, consent_source: "staff_form", consent_at: 1.year.ago }.merge(attrs))
  end

  def donate(donor, days_ago, status: "completed")
    Donation.create!(donor: donor, blood_bank: institutions(:colombo_bank), collected_by: users(:technician).id,
                     collected_at: days_ago.days.ago, precheck_outcome: "passed", status: status)
  end

  def names(params = {})
    get "/api/v1/medical_officer/candidates", params: { blood_group: "O-" }.merge(params), headers: @headers
    assert_response :success
    json["candidates"].map { |c| c["full_name"] }
  end

  test "other roles are refused (403)" do
    get "/api/v1/medical_officer/candidates", headers: auth(users(:technician))
    assert_response :forbidden
  end

  test "a donor who passes every rule is listed, with count and last donation" do
    ok = candidate("Ready Donor")
    donate(ok, 200)
    donate(ok, 400)
    assert_equal ["Ready Donor"], names
    row = json["candidates"].first
    assert_equal [2, format("DN-%05d", ok.id)], [row["donations_count"], row["donor_code"]]
    assert_nil row["phone"], "no full phone numbers in the review list"
    assert_equal "071 ••• #{ok.phone[-4..]}", row["phone_masked"]
    assert_equal (Date.current - 120).iso8601, json["cutoff"]
  end

  test "never donated: listed (first-time donors can be called up)" do
    candidate("First Timer")
    assert_equal ["First Timer"], names
  end

  test "each rule removes a donor, and the excluded counts say why" do
    donate(candidate("Too Recent"), 30)
    candidate("No Consent", sms_consent: false, consent_source: nil, consent_at: nil)
    candidate("Opted Out", do_not_contact: true, opted_out_at: 1.day.ago)
    candidate("Paused", callup_suppressed: true)
    candidate("Closed", status: "inactive")
    deferred = candidate("Deferred")
    DonorDeferral.create!(donor: deferred, recorded_by: users(:technician).id, category_code: "temporary",
                          start_date: Date.current - 1, end_date: Date.current + 10)

    assert_empty names
    assert_equal({ "inactive" => 1, "no_consent" => 1, "do_not_contact" => 1, "paused" => 1,
                   "deferred" => 1, "donated_recently" => 1 }, json["excluded"])
  end

  test "an ended deferral and an incomplete recent donation do not block" do
    d = candidate("Back Again")
    DonorDeferral.create!(donor: d, recorded_by: users(:technician).id, category_code: "travel",
                          start_date: Date.current - 90, end_date: Date.current - 30)
    donate(d, 200)
    donate(d, 5, status: "incomplete")
    assert_equal ["Back Again"], names
  end

  test "group and district filters; oldest last donation first" do
    donate(candidate("Waited Longest"), 400)
    donate(candidate("Waited Less"), 150)
    candidate("Other Group", group: "A+")
    candidate("Other District", district: "Kandy")
    assert_equal ["Waited Longest", "Waited Less"], names(district: "Colombo")
  end

  test "last donation before: can only be stricter than the rule" do
    donate(candidate("Long Ago"), 300)
    donate(candidate("Middle"), 150)
    assert_equal ["Long Ago"], names(last_before: (Date.current - 200).iso8601)
    assert_equal ["Long Ago", "Middle"], names(last_before: Date.current.iso8601) # later than the rule: ignored
    assert_equal (Date.current - 120).iso8601, json["cutoff"]
  end

  test "a bad date is a clear 422" do
    get "/api/v1/medical_officer/candidates", params: { last_before: "10/07/2026" }, headers: @headers
    assert_response :unprocessable_content
  end

  test "no active rule set: no list at all (fail closed, FR-16)" do
    candidate("Anyone")
    rule_sets(:active).update_column(:status, "retired")
    get "/api/v1/medical_officer/candidates", headers: @headers
    assert_response :unprocessable_content
    assert_match "No active rule set", json["error"]
  end
end
