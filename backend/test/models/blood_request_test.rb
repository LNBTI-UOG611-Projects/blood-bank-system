require "test_helper"
require_relative "../support/inventory_test_data"

# FR-25 – FR-28 and the shared request rules every role uses
class BloodRequestTest < ActiveSupport::TestCase
  include InventoryTestData

  test "queue order: high first, then oldest tier entry, then id (FR-28)" do
    old_standard = make_request(urgency: "standard", minutes_ago: 90)
    new_high = make_request(urgency: "high", minutes_ago: 5)
    old_high = make_request(urgency: "high", minutes_ago: 30)
    assert_equal [old_high, new_high, old_standard], BloodRequest.where(id: [old_standard, new_high, old_high]).queue_order.to_a
  end

  test "allocation_status follows the counters (PRD §5.3)" do
    r = BloodRequest.new(status: "under_review", quantity_requested: 3, quantity_reserved: 0, quantity_issued: 0)
    assert_equal "waiting_for_stock", r.allocation_status
    r.quantity_reserved = 2
    assert_equal "partially_reserved", r.allocation_status
    r.quantity_reserved = 3
    assert_equal "reserved", r.allocation_status
    r.quantity_reserved, r.quantity_issued = 1, 2
    assert_equal "partially_issued", r.allocation_status
    r.quantity_reserved, r.quantity_issued = 0, 3
    assert_equal "fulfilled", r.allocation_status

    cancelling = BloodRequest.new(status: "cancellation_requested", quantity_requested: 2, quantity_reserved: 0, quantity_issued: 1)
    assert_equal "closed_partially_fulfilled", cancelling.allocation_status
    cancelling.quantity_issued = 0
    assert_equal "cancelled", cancelling.allocation_status
  end

  test "reserved + issued can never pass requested (FR-26), in the model and the database" do
    r = make_request(qty: 2)
    r.quantity_reserved = 3
    assert_not r.valid?
    assert_raises(ActiveRecord::StatementInvalid) { r.update_columns(quantity_reserved: 3) }
  end

  test "no patient identifiers: an NIC-shaped reference code is refused (FR-04)" do
    r = make_request
    r.reference_code = "200012345678"
    assert_not r.valid?
    r.reference_code = "WARD7-0042"
    assert r.valid?
  end

  test "a hospital can only ask a linked blood bank (FR-25)" do
    r = BloodRequest.new(hospital: institutions(:colombo_hospital), blood_bank: kandy_bank, requested_by: users(:requester).id,
                         blood_group: "O+", component_type: "red_cells", quantity_requested: 1, urgency: "standard")
    assert_not r.valid?
    assert_includes r.errors[:blood_bank], "is not linked to this hospital"
  end

  test "ONE availability rule: expired at the exact second is not available (PRD §5.1 rule 4)" do
    travel_to Time.zone.local(2026, 12, 17, 10, 0, 0) do
      on_the_edge = make_unit(expires_at: Time.current)
      fine = make_unit(expires_at: 1.minute.from_now)
      not_screened = make_unit(status: "pending_screening", screening: "pending")
      ids = BloodUnit.available.pluck(:id)
      assert_includes ids, fine.id
      assert_not_includes ids, on_the_edge.id
      assert_not_includes ids, not_screened.id
    end
  end
end
