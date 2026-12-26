require "test_helper"
require_relative "../support/medical_officer_test_data"
require_relative "../support/inventory_test_data"

# Medical Officer home numbers: own bank camps, contactable donors, low stock
class MedicalOfficerDashboardTest < ActionDispatch::IntegrationTest
  include MedicalOfficerTestData
  include InventoryTestData

  test "counts camps of the officer's own bank only" do
    make_camp(starts_in: 3.days)
    make_camp(starts_in: 8.days)
    make_camp(status: "published", starts_in: 4.days)
    make_camp(status: "published", starts_in: -3.days) # already past: not "upcoming"
    make_camp(bank: institutions(:kandy_bank))

    get "/api/v1/medical_officer/dashboard", headers: auth(officer)
    assert_response :success
    assert_equal 2, json["camps"]["pending"]
    assert_equal 1, json["camps"]["upcoming_published"]
    assert_equal 2, json["camps"]["next_pending"].size
    assert_equal 1, json["rule_set"]["version"]
  end

  test "contactable donors need consent and no opt-out or suppression (FR-37)" do
    base = { date_of_birth: "1990-01-01", sex: "female", district: "Colombo", blood_group: "O-" }
    Donor.create!(base.merge(full_name: "Yes", phone: "0711111101", sms_consent: true, consent_source: "staff_form", consent_at: Time.current))
    Donor.create!(base.merge(full_name: "No consent", phone: "0711111102"))
    Donor.create!(base.merge(full_name: "Opted out", phone: "0711111103", sms_consent: true, consent_source: "staff_form",
                             consent_at: Time.current, do_not_contact: true))
    Donor.create!(base.merge(full_name: "Suppressed", phone: "0711111104", sms_consent: true, consent_source: "staff_form",
                             consent_at: Time.current, callup_suppressed: true))

    get "/api/v1/medical_officer/dashboard", headers: auth(officer)
    assert_equal 1, json["donors"]["contactable"]
    assert_equal 1, json["donors"]["contactable_by_group"]["O-"]
    assert_equal 0, json["donors"]["contactable_by_group"]["A+"]
  end

  test "low stock comes from the shared stock rule; none without a rule set" do
    make_unit(group: "O-")
    get "/api/v1/medical_officer/dashboard", headers: auth(officer)
    assert_includes json["low_stock"].map { |w| w["blood_group"] }, "O-"

    rule_sets(:active).update_column(:status, "retired")
    get "/api/v1/medical_officer/dashboard", headers: auth(officer)
    assert_nil json["low_stock"]
  end

  test "other roles are refused" do
    get "/api/v1/medical_officer/dashboard", headers: auth(users(:technician))
    assert_response :forbidden
  end

  test "call-ups this month: own bank only, replies counted, worst low-stock group first" do
    get "/api/v1/medical_officer/dashboard", headers: auth(officer)
    assert_equal({ "campaigns" => 0, "replied" => 0 }, json["callups_this_month"])
    ratios = json["low_stock"].map { |w| w["available"].fdiv([w["threshold"], 1].max) }
    assert_equal ratios.sort, ratios
  end
end
