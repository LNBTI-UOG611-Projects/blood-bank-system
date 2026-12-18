require "test_helper"
require_relative "../support/medical_officer_test_data"

# FR-09 / AC-06: only the Medical Officer approves camp publication, for their own blood bank
class MedicalOfficerCampsTest < ActionDispatch::IntegrationTest
  include MedicalOfficerTestData

  setup { @headers = auth(officer) }

  test "other roles are refused (403)" do
    get "/api/v1/medical_officer/camps", headers: auth(users(:bank_manager))
    assert_response :forbidden
  end

  test "pending list: own bank only, soonest first" do
    later = make_camp(starts_in: 9.days, name: "Later camp")
    sooner = make_camp(starts_in: 2.days, name: "Sooner camp")
    make_camp(status: "draft", name: "Still a draft")
    make_camp(bank: institutions(:kandy_bank), name: "Kandy camp")

    get "/api/v1/medical_officer/camps", headers: @headers
    assert_response :success
    assert_equal [sooner.id, later.id], json["camps"].map { |c| c["id"] }
    assert_equal "Test Camp Manager", json["camps"].first["manager_name"]
  end

  test "approve: published, approver recorded, audited" do
    camp = make_camp
    post "/api/v1/medical_officer/camps/#{camp.id}/approve", headers: @headers
    assert_response :success
    assert_equal "published", json["camp"]["status"]
    assert_equal "Test Medical Officer", json["camp"]["approved_by_name"]
    assert_equal officer.id, camp.reload.approved_by
    assert_equal "camp.approved", last_audit.action
  end

  test "only a pending camp can be approved, and not after it started" do
    draft = make_camp(status: "draft")
    post "/api/v1/medical_officer/camps/#{draft.id}/approve", headers: @headers
    assert_response :unprocessable_content

    started = make_camp(starts_in: -1.hour)
    post "/api/v1/medical_officer/camps/#{started.id}/approve", headers: @headers
    assert_response :unprocessable_content
    assert_equal "pending_approval", started.reload.status
  end

  test "reject: reason required, back to draft with the reason, audited" do
    camp = make_camp
    post "/api/v1/medical_officer/camps/#{camp.id}/reject", headers: @headers, as: :json, params: { reason: "" }
    assert_response :unprocessable_content

    post "/api/v1/medical_officer/camps/#{camp.id}/reject", headers: @headers, as: :json,
                                                            params: { reason: "Venue has no cold storage" }
    assert_response :success
    assert_equal ["draft", "Venue has no cold storage"], [camp.reload.status, camp.rejection_reason]
    assert_equal "camp.rejected", last_audit.action

    get "/api/v1/medical_officer/camps", params: { view: "returned" }, headers: @headers
    assert_equal [camp.id], json["camps"].map { |c| c["id"] }
  end

  test "another bank's camp is not found (404)" do
    camp = make_camp(bank: institutions(:kandy_bank))
    post "/api/v1/medical_officer/camps/#{camp.id}/approve", headers: @headers
    assert_response :not_found
    assert_equal "pending_approval", camp.reload.status
  end

  test "approve with an optional comment: saved as the audit reason" do
    camp = make_camp
    post "/api/v1/medical_officer/camps/#{camp.id}/approve", headers: auth(officer), as: :json, params: { note: "Please share the venue map" }
    assert_response :success
    assert_equal ["camp.approved", "Please share the venue map"], [last_audit.action, last_audit.reason]
  end

  test "tab counts and sponsor names (offers still on only)" do
    camp = make_camp
    make_camp(status: "published")
    make_camp(bank: institutions(:kandy_bank))
    sponsor_user = User.create!(email: "sponsor.test@bbms.test", full_name: "Sponsor", role: "sponsor", password: "Synthetic#2026")
    conn = BloodCamp.connection
    sponsor_id = conn.select_value(BloodCamp.sanitize_sql_array([<<~SQL, sponsor_user.id]))
      INSERT INTO sponsors (user_id, sponsor_type, organisation_name, contact_person, phone, created_at, updated_at)
      VALUES (?, 'organisation', 'Lanka Foods (Pvt) Ltd', 'Synthetic Contact', '0770000000', now(), now()) RETURNING id
    SQL
    conn.execute(BloodCamp.sanitize_sql_array([<<~SQL, camp.id, sponsor_id, camp.id, sponsor_id]))
      INSERT INTO camp_sponsorships (camp_id, sponsor_id, support_type, description, status, created_at, updated_at)
      VALUES (?, ?, 'refreshments', 'Tea', 'accepted', now(), now()), (?, ?, 'venue', 'Hall', 'declined', now(), now())
    SQL

    get "/api/v1/medical_officer/camps", headers: @headers
    assert_response :success
    assert_equal({ "pending" => 1, "published" => 1, "returned" => 0, "all" => 2 }, json["counts"])
    assert_equal ["Lanka Foods (Pvt) Ltd"], json["camps"].first["sponsors"]
  end
end
