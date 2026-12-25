require "test_helper"

# FR-02 / FR-25: blood banks, hospitals and their links
class InstitutionTest < ActiveSupport::TestCase
  test "name must be unique, ignoring capital letters" do
    inst = Institution.new(name: "colombo blood bank (TEST)", kind: "blood_bank")
    assert_not inst.valid?
    assert inst.errors[:name].any?
  end

  test "kind must be blood_bank or hospital" do
    assert_not Institution.new(name: "Shop", kind: "shop").valid?
  end

  test "only blood banks can have a bank type" do
    hospital = Institution.new(name: "New Hospital", kind: "hospital", bank_type: "cluster_centre")
    assert_not hospital.valid?
    assert_includes hospital.errors[:bank_type], "is only for blood banks"
  end

  test "kind cannot be changed after creation" do
    bank = institutions(:kandy_bank)
    bank.kind = "hospital"
    assert_not bank.valid?
    assert_includes bank.errors[:kind], "cannot be changed after creation"
  end

  test "a hospital lists only its active linked blood banks" do
    assert_equal [institutions(:colombo_bank)], institutions(:colombo_hospital).linked_blood_banks.to_a
    assert_empty institutions(:kandy_hospital).linked_blood_banks
    assert_equal [institutions(:colombo_hospital)], institutions(:colombo_bank).linked_hospitals.to_a
  end

  test "the database itself rejects an unknown kind (CHECK constraint)" do
    # save(validate: false) skips Rails, so only PostgreSQL can stop it
    assert_raises(ActiveRecord::StatementInvalid) do
      Institution.new(name: "Bypass", kind: "shop").save(validate: false)
    end
  end
end
