require "test_helper"

class BloodRequestTest < ActiveSupport::TestCase
  setup do
    @bank = Institution.create!(name: "Test Bank", kind: "blood_bank")
    @hospital = Institution.create!(name: "Test Hospital", kind: "hospital")
    HospitalBankLink.create!(hospital: @hospital, blood_bank: @bank)
    @requester = User.create!(
      email: "requester-model@example.test",
      full_name: "Synthetic Requester",
      role: "hospital_requester",
      institution: @hospital,
      password: "Password123!"
    )
  end

  test "accepts approved request values and calculates remaining quantity" do
    request = build_request(quantity_requested: 4, quantity_reserved: 1, quantity_issued: 1)

    assert request.valid?, request.errors.full_messages.to_sentence
    assert_equal 2, request.quantity_remaining
  end

  test "rejects patient-like reference codes and identifying notes" do
    request = build_request(
      reference_code: "123456789V",
      note: "Patient passport is recorded elsewhere"
    )

    assert_not request.valid?
    assert request.errors[:reference_code].any?
    assert request.errors[:note].any?
  end

  test "rejects a bank that is not linked to the hospital" do
    other_bank = Institution.create!(name: "Other Test Bank", kind: "blood_bank")
    request = build_request(blood_bank: other_bank)

    assert_not request.valid?
    assert request.errors[:blood_bank].any?
  end

  test "rejects a needed-by time that is not in the future" do
    request = build_request(needed_by: 1.minute.ago)

    assert_not request.valid?
    assert_includes request.errors[:needed_by], "must be in the future"
  end

  private

  def build_request(overrides = {})
    BloodRequest.new(
      {
        hospital: @hospital,
        blood_bank: @bank,
        requester: @requester,
        ward: "Ward T",
        reference_code: "TEST-REF",
        blood_group: "O+",
        component_type: "red_cells",
        quantity_requested: 2,
        quantity_reserved: 0,
        quantity_issued: 0,
        urgency: "standard",
        needed_by: 1.day.from_now,
        status: "submitted"
      }.merge(overrides)
    )
  end
end
