require "test_helper"

# rails demo:seed / demo:clear write consistent rows into the REAL tables and remove only their own rows
class DemoDataTest < ActiveSupport::TestCase
  setup do
    # The demo looks up the synthetic seed accounts by name/email (as after rails db:seed)
    c_bank = Institution.create!(name: "Colombo Blood Bank (synthetic)", kind: "blood_bank")
    k_bank = Institution.create!(name: "Kandy Blood Bank (synthetic)", kind: "blood_bank")
    c_hosp = Institution.create!(name: "Colombo General Hospital (synthetic)", kind: "hospital")
    k_hosp = Institution.create!(name: "Kandy Teaching Hospital (synthetic)", kind: "hospital")
    HospitalBankLink.create!(hospital: c_hosp, blood_bank: c_bank)
    HospitalBankLink.create!(hospital: k_hosp, blood_bank: k_bank)
    users(:technician).update!(email: "technician@bbms.test", institution: c_bank)
    users(:kandy_technician).update!(email: "kandy.technician@bbms.test", institution: k_bank)
    users(:requester).update!(email: "requester@bbms.test", institution: c_hosp)
    User.create!(email: "technician2@bbms.test", full_name: "Tech 2", role: "technician", institution: c_bank, password: "Synthetic#2026")
    User.create!(email: "kandy.requester@bbms.test", full_name: "Kandy req", role: "hospital_requester", institution: k_hosp, password: "Synthetic#2026")
    @bank = c_bank
  end

  test "seed is consistent with every shared rule, and clear removes only demo rows" do
    real_donor = Donor.create!(full_name: "Real Test Donor", date_of_birth: "1991-02-02", sex: "female", phone: "0719999999", district: "Galle")

    DemoData::BankManager.seed!(out: nil)
    DemoData::BankManager.seed!(out: nil) # running twice gives the same amount, not double

    units = BloodUnit.where("unit_code LIKE 'DEMO-%'")
    assert_equal 83, units.count
    assert BloodUnit.available.for_bank(@bank.id).count.positive?

    BloodRequest.where("reference_code LIKE 'DEMO-%'").find_each do |r|
      assert_equal r.reservations.active.count, r.quantity_reserved, "#{r.reference_code} reserved counter"
      assert_equal r.blood_issues.where(status: "confirmed").count, r.quantity_issued, "#{r.reference_code} issued counter"
    end
    Reservation.active.includes(:blood_unit).find_each do |res|
      assert_equal "reserved", res.blood_unit.status
      assert res.current?, "active demo reservations are still running"
    end
    assert units.where(status: "issued").all? { |u| u.reservations.where(status: "issued").exists? }

    low = Inventory::Stock.low_stock(@bank.id, RuleSet.current!).map { |w| w[:blood_group] }
    assert_equal %w[AB- O-], low.sort

    assert_equal 1, DonorDeferral.active_on.joins(:donor).where("donors.full_name LIKE 'Demo donor%'").count

    # "Find eligible donors" has candidates in the demo: 3 O- at Colombo (two past donors + a first-timer)
    candidates = Campaigns::Candidates.call(blood_group: "O-", district: "Colombo")
    assert_equal 3, candidates.donors.where("donors.full_name LIKE 'Demo donor%'").count

    DemoData::BankManager.clear!(out: nil)
    assert_equal 0, DonorDeferral.joins(:donor).where("donors.full_name LIKE 'Demo donor%'").count
    assert_equal 0, BloodUnit.where("unit_code LIKE 'DEMO-%'").count
    assert_equal 0, BloodRequest.where("reference_code LIKE 'DEMO-%'").count
    assert_equal 0, Donor.where("full_name LIKE 'Demo donor%'").count
    assert Donor.exists?(real_donor.id), "real rows are never removed"
  end

  test "clear and re-seed still work after the officer sent a call-up to demo donors" do
    officer = User.create!(email: "officer@bbms.test", full_name: "MO", role: "medical_officer", institution: @bank, password: "Synthetic#2026")
    DemoData::BankManager.seed!(out: nil)
    ids = Campaigns::Candidates.call(blood_group: "O-", district: "Colombo").donors.pluck(:id)
    campaign = Campaigns::Create.call!(actor: officer, blood_group: "O-", district: "Colombo", donor_ids: ids,
                                       message: "Please visit the blood bank this week.").campaign
    Campaigns::Send.call!(actor: officer, campaign: campaign)

    DemoData::BankManager.seed!(out: nil) # seed starts with clear!: must not hit the sms_logs foreign key
    refute SmsCampaign.exists?(campaign.id), "a call-up left with no messages is removed too"
    assert_equal 0, SmsLog.count
  end

  test "demo camps: 3 waiting for approval, published ones have an approver, clear removes only demo camps" do
    User.create!(email: "campmanager@bbms.test", full_name: "CM", role: "camp_manager", institution: @bank, password: "Synthetic#2026")
    User.create!(email: "officer@bbms.test", full_name: "MO", role: "medical_officer", institution: @bank, password: "Synthetic#2026")

    DemoData::MedicalOfficer.seed!(out: nil)
    demo = BloodCamp.where("name LIKE 'Demo camp%'")
    assert_equal 3, demo.where(status: "pending_approval").count
    assert demo.where(status: "published").all? { |c| c.approved_by.present? }
    assert_equal 1, demo.where(status: "draft").where.not(rejection_reason: nil).count

    DemoData::MedicalOfficer.clear!(out: nil)
    assert_equal 0, BloodCamp.where("name LIKE 'Demo camp%'").count
  end

  test "clear works after people used the demo rows in the app" do
    officer = User.create!(email: "officer@bbms.test", full_name: "MO", role: "medical_officer", institution: @bank, password: "Synthetic#2026")
    User.create!(email: "campmanager@bbms.test", full_name: "CM", role: "camp_manager", institution: @bank, password: "Synthetic#2026")
    DemoData::BankManager.seed!(out: nil)
    DemoData::MedicalOfficer.seed!(out: nil)
    camp = BloodCamp.published.where("name LIKE 'Demo camp%'").first
    demo_donor = Donor.find_by!(full_name: "Demo donor 01")

    # a real donor books a demo camp and donates there
    donor = Donor.create!(full_name: "Real Donor", date_of_birth: "1990-01-01", sex: "male", phone: "0711111111", district: "Colombo")
    booking = Appointment.create!(donor: donor, camp: camp, scheduled_at: camp.starts_at)
    donation = Donation.create!(donor: donor, blood_bank: @bank, camp: camp, appointment: booking, collected_by: users(:technician).id,
                                collected_at: Time.current, precheck_outcome: "passed", volume_ml: 450)
    Appointment.create!(donor: demo_donor, camp: camp, scheduled_at: camp.starts_at)
    # a sponsor offers support, and a camp notice is sent
    sponsor_user = User.create!(email: "s@bbms.test", full_name: "Sponsor", role: "sponsor", password: "Synthetic#2026")
    sponsor = Sponsor.create!(user: sponsor_user, sponsor_type: "person", contact_person: "Sponsor", phone: "0112000000")
    CampSponsorship.create!(camp: camp, sponsor: sponsor, support_type: "other", description: "Chairs")
    notice = SmsCampaign.create!(blood_bank_id: @bank.id, campaign_type: "camp_notice", camp_id: camp.id, message_template: "Hello",
                                 status: "completed", created_by: officer.id)
    SmsLog.create!(sms_campaign: notice, donor: donor, status: "delivered", attempts: 1)
    # a demo unit is held for a real request
    unit = BloodUnit.available.for_bank(@bank.id).where("unit_code LIKE 'DEMO-%'").first
    request = BloodRequest.create!(hospital: users(:requester).institution, blood_bank: @bank, requested_by: users(:requester).id,
                                   reference_code: "REAL-1", blood_group: unit.blood_group, component_type: unit.component_type,
                                   quantity_requested: 1, urgency: "standard")
    Requests::ReserveUnits.call!(actor: users(:technician).reload, blood_request: request, unit_ids: [unit.id])

    DemoData::BankManager.seed!(out: nil) # both start with clear!
    DemoData::MedicalOfficer.seed!(out: nil)

    assert_nil donation.reload.camp_id, "the real donation is kept, without the demo camp"
    assert_equal [0, "waiting_for_stock"], [request.reload.quantity_reserved, request.status]
    assert_equal 6, BloodCamp.where("name LIKE 'Demo camp%'").count
    assert Sponsor.exists?(sponsor.id)
  end
end
