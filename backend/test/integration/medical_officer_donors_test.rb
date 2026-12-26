require "test_helper"
require_relative "../support/medical_officer_test_data"

# FR-07 (officer part), FR-23 (read-only deferrals), FR-37 (contact flags)
class MedicalOfficerDonorsTest < ActionDispatch::IntegrationTest
  include MedicalOfficerTestData

  setup do
    @headers = auth(officer)
    @kasuni = make_donor("Kasuni Silva", "0711000001", "O+", "Colombo")
    @nimal = make_donor("Nimal Perera", "0711000002", "A-", "Gampaha")
    @old = make_donor("Old Record", "0711000003", "B+", "Colombo", status: "inactive")
  end

  def make_donor(name, phone, group, district, status: "active")
    Donor.create!(full_name: name, phone: phone, blood_group: group, district: district, status: status,
                  date_of_birth: "1992-05-05", sex: "female")
  end

  def donate(donor, days_ago)
    Donation.create!(donor: donor, blood_bank: institutions(:colombo_bank), collected_by: users(:technician).id,
                     collected_at: days_ago.days.ago, precheck_outcome: "passed")
  end

  def defer(donor, from:, to:)
    DonorDeferral.create!(donor: donor, recorded_by: users(:technician).id, category_code: "temporary",
                          start_date: Date.current + from, end_date: to && Date.current + to)
  end

  test "other roles are refused (403)" do
    get "/api/v1/medical_officer/donors", headers: auth(users(:bank_manager))
    assert_response :forbidden
  end

  test "search by donor ID, name or phone" do
    get "/api/v1/medical_officer/donors", params: { q: format("DN-%05d", @kasuni.id) }, headers: @headers
    assert_equal [@kasuni.id], json["donors"].map { |d| d["id"] }
    assert_equal format("DN-%05d", @kasuni.id), json["donors"].first["donor_code"]

    get "/api/v1/medical_officer/donors", params: { q: "Kasuni Silva" }, headers: @headers
    assert_equal [@kasuni.id], json["donors"].map { |d| d["id"] }

    get "/api/v1/medical_officer/donors", params: { q: "nimal" }, headers: @headers
    assert_equal [@nimal.id], json["donors"].map { |d| d["id"] }

    get "/api/v1/medical_officer/donors", params: { q: "071 100 0003" }, headers: @headers
    assert_equal [@old.id], json["donors"].map { |d| d["id"] }

    # a donor ID never matches phone numbers that happen to contain the same digits
    get "/api/v1/medical_officer/donors", params: { q: @nimal.id.to_s }, headers: @headers
    assert_equal [@nimal.id], json["donors"].map { |d| d["id"] }
  end

  test "filters: group, district and status (deferred = deferral active today)" do
    defer(@kasuni, from: -2, to: 10)
    defer(@nimal, from: -60, to: -30) # ended: Nimal is active again

    get "/api/v1/medical_officer/donors", params: { status: "deferred" }, headers: @headers
    assert_equal [@kasuni.id], json["donors"].map { |d| d["id"] }

    get "/api/v1/medical_officer/donors", params: { status: "active", district: "Gampaha" }, headers: @headers
    assert_equal [@nimal.id], json["donors"].map { |d| d["id"] }

    get "/api/v1/medical_officer/donors", params: { status: "inactive" }, headers: @headers
    assert_equal [["inactive", @old.id]], json["donors"].map { |d| [d["status"], d["id"]] }

    get "/api/v1/medical_officer/donors", params: { blood_group: "A-" }, headers: @headers
    assert_equal [@nimal.id], json["donors"].map { |d| d["id"] }
    assert_includes json["districts"], "Gampaha"
    assert_equal Donor.count, json["meta"]["registered"]
  end

  test "list shows the last completed donation" do
    donate(@kasuni, 40)
    recent = donate(@kasuni, 10)
    get "/api/v1/medical_officer/donors", params: { q: "Kasuni" }, headers: @headers
    assert_equal recent.collected_at.to_i, Time.zone.parse(json["donors"].first["last_donation_at"]).to_i
  end

  test "detail: donations, next planning date from the rule set, deferrals (read-only)" do
    last = donate(@kasuni, 10)
    donate(@kasuni, 200)
    defer(@kasuni, from: -300, to: -250)

    get "/api/v1/medical_officer/donors/#{@kasuni.id}", headers: @headers
    assert_response :success
    donor = json["donor"]
    assert_equal 2, donor["donations_count"]
    assert_equal (last.collected_at.to_date + 120).iso8601, donor["next_eligible_on"]
    assert_equal [false], donor["deferrals"].map { |f| f["active"] }
    assert_equal 2, donor["history"].size
    assert_equal "active", donor["status"]
  end

  test "no active rule set: no next date (fail closed)" do
    donate(@kasuni, 10)
    rule_sets(:active).update_column(:status, "retired")
    get "/api/v1/medical_officer/donors/#{@kasuni.id}", headers: @headers
    assert_nil json["donor"]["next_eligible_on"]
  end

  test "edit contact details: saved, audited with field names only" do
    patch "/api/v1/medical_officer/donors/#{@kasuni.id}", headers: @headers, as: :json,
                                                         params: { donor: { phone: "0719999000", district: "Kandy" } }
    assert_response :success
    assert_equal %w[0719999000 Kandy], [@kasuni.reload.phone, @kasuni.district]
    assert_equal "donor.updated", last_audit.action
    assert_equal %w[district phone], last_audit.details["fields"].sort
    assert_not_includes last_audit.details.to_json, "0719999000"
  end

  test "opt-out needs a reason and keeps its time; turning it off clears the time" do
    patch "/api/v1/medical_officer/donors/#{@kasuni.id}", headers: @headers, as: :json, params: { donor: { do_not_contact: true } }
    assert_response :unprocessable_content

    patch "/api/v1/medical_officer/donors/#{@kasuni.id}", headers: @headers, as: :json,
                                                         params: { donor: { do_not_contact: true }, reason: "Donor phoned to opt out" }
    assert_response :success
    assert @kasuni.reload.do_not_contact
    assert_not_nil @kasuni.opted_out_at
    assert_equal "Donor phoned to opt out", last_audit.reason

    patch "/api/v1/medical_officer/donors/#{@kasuni.id}", headers: @headers, as: :json,
                                                         params: { donor: { do_not_contact: false }, reason: "Donor asked to receive call-ups again" }
    assert_nil @kasuni.reload.opted_out_at
  end

  test "SMS consent and blood group cannot be changed here" do
    patch "/api/v1/medical_officer/donors/#{@kasuni.id}", headers: @headers, as: :json,
                                                         params: { donor: { sms_consent: true, blood_group: "AB-" } }
    assert_response :unprocessable_content
    assert_equal ["O+", false], [@kasuni.reload.blood_group, @kasuni.sms_consent]
  end

  test "per_page=10 gives pages of 10 donors" do
    12.times { |i| make_donor("Paged donor #{i}", format("07755%05d", i), "B+", "Matara") }
    get "/api/v1/medical_officer/donors", params: { per_page: 10, page: 2, district: "Matara" }, headers: @headers
    assert_response :success
    assert_equal 2, json["donors"].size
    assert_equal [2, 10, 12, 2], json["meta"].values_at("page", "per_page", "total", "pages")
  end
end
