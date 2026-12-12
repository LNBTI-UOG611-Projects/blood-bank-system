require "test_helper"

class HospitalBankLinkTest < ActiveSupport::TestCase
  test "links a hospital to a blood bank" do
    link = HospitalBankLink.new(hospital: institutions(:kandy_hospital), blood_bank: institutions(:kandy_bank))
    assert link.valid?
  end

  test "the hospital side must be a hospital and the bank side a blood bank" do
    link = HospitalBankLink.new(hospital: institutions(:kandy_bank), blood_bank: institutions(:kandy_hospital))
    assert_not link.valid?
    assert_includes link.errors[:hospital], "must be a hospital"
    assert_includes link.errors[:blood_bank], "must be a blood bank"
  end

  test "the same pair cannot be linked twice" do
    link = HospitalBankLink.new(hospital: institutions(:colombo_hospital), blood_bank: institutions(:colombo_bank))
    assert_not link.valid?
  end
end
