require "test_helper"

# AC-08, AC-09, AC-10: availability predicate and unit state rules.
class BloodUnitTest < ActiveSupport::TestCase
  test "passed screening with valid rule set makes a unit Available" do
    unit = make_unit(screening: "Passed")
    assert_equal "Available", unit.state
    assert_includes BloodUnit.available, unit
  end

  test "pending and failed screening never count as available" do
    pending = make_unit(screening: "Pending")
    failed = make_unit(screening: "Failed")
    assert_equal "PendingScreening", pending.state
    assert_equal "Quarantined", failed.state
    refute_includes BloodUnit.available, pending
    refute_includes BloodUnit.available, failed
  end

  test "current time equal to expiry is expired (exact boundary)" do
    unit = make_unit
    assert_includes BloodUnit.available(unit.expires_at - 1.second), unit
    refute_includes BloodUnit.available(unit.expires_at), unit
    assert unit.expired?(unit.expires_at)
  end

  test "missing rule set fails closed" do
    world[:rules].update!(active: false)
    unit = make_unit(screening: "Passed")
    assert_nil unit.expires_at
    assert_equal "PendingScreening", unit.state
    refute_includes BloodUnit.available, unit
  end

  test "terminal states cannot be restored" do
    unit = make_unit
    Inventory::Discard.call(unit: unit, actor: world[:tech1], reason: "Bag damaged (synthetic)")
    assert_raises(Bbms::IllegalTransition) { unit.transition_to!("Available", actor: world[:manager]) }
  end

  test "quarantined unit cannot go directly to Available" do
    unit = make_unit(screening: "Failed")
    assert_raises(Bbms::IllegalTransition) { unit.transition_to!("Available", actor: world[:tech1]) }
    Inventory::Revalidate.call(unit: unit, actor: world[:tech1], reason: "Correction requested")
    assert_equal "PendingScreening", unit.reload.state
  end

  test "volume must be positive and unit code unique" do
    unit = make_unit
    dup = unit.dup
    dup.volume_ml = 0
    refute dup.valid?
    assert dup.errors[:volume_ml].any?
    assert dup.errors[:unit_code].any?
  end

  test "stock summary uses the same predicate as reservation" do
    make_unit
    make_unit(screening: "Pending")
    make_unit(screening: "Failed")
    rows = Inventory::Stock.new(blood_bank_id: world[:bank_a].id).summary[:rows]
    assert_equal 1, rows.find { |r| r[:blood_group] == "O+" && r[:component] == "RedCells" }[:available]
  end
end
