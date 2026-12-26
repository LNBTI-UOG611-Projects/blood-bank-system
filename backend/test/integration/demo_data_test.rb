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
end
