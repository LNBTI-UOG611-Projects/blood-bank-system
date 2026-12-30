require "test_helper"
require_relative "../support/medical_officer_test_data"

# The Camp manager's home page shows real numbers of their own blood bank
class CampManagerDashboardTest < ActionDispatch::IntegrationTest
  include MedicalOfficerTestData

  test "counts upcoming camps, camps to approve and booked donors of the own bank only" do
    make_camp(status: "published", starts_in: 9.days, name: "Later camp")
    sooner = make_camp(status: "published", starts_in: 2.days, name: "Sooner camp")
    make_camp(status: "pending_approval")
    make_camp(status: "draft")
    other = make_camp(status: "published", starts_in: 1.day, bank: institutions(:kandy_bank))
    book(sooner, "booked")
    book(sooner, "cancelled")
    book(other, "booked")

    get "/api/v1/camp_manager/dashboard", headers: auth(camp_manager)
    assert_response :success
    assert_equal [2, 1, 1, 0], json.values_at("upcoming_camps", "pending_approval", "booked_donors", "offers_waiting")
    assert_equal sooner.id, json.dig("next_camp", "id")
  end

  test "a bank without camps gets zeros, other roles are refused" do
    get "/api/v1/camp_manager/dashboard", headers: auth(camp_manager)
    assert_equal [0, nil], json.values_at("upcoming_camps", "next_camp")

    get "/api/v1/camp_manager/dashboard", headers: auth(users(:technician))
    assert_response :forbidden
  end

  private

  def book(camp, status)
    @phone = (@phone || 770_001_000) + 1
    donor = Donor.create!(full_name: "Synthetic Test Donor", date_of_birth: Date.new(1990, 1, 1), sex: "female",
                          phone: "0#{@phone}", district: "Colombo", blood_group: "O+", status: "active")
    Appointment.create!(donor: donor, camp: camp, scheduled_at: camp.starts_at, status: status)
  end
end
