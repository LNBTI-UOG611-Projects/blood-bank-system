require "test_helper"

# AC-11–AC-17: FEFO, reservation, quantity invariants, two-person issue.
class ReservationAndIssueTest < ActiveSupport::TestCase
  test "FEFO orders candidates by expiry then unit id" do
    late = make_unit(collected_at: 1.day.ago, code: "T-B")
    early = make_unit(collected_at: 10.days.ago, code: "T-C")
    tie = make_unit(collected_at: 10.days.ago, code: "T-A")
    tie.update_columns(expires_at: early.expires_at)
    assert_equal [tie, early, late].map(&:id), BloodUnit.available.fefo.pluck(:id)
  end

  test "reserving updates unit and request state and respects quantity" do
    req = reviewed_request(qty: 1)
    assert_equal "WaitingForStock", req.state
    u1 = make_unit
    u2 = make_unit
    Requests::ReserveUnits.call(request: req, unit_ids: [u1.id], actor: world[:tech1])
    assert_equal "Reserved", u1.reload.state
    assert_equal "Reserved", req.reload.state
    assert_raises(Bbms::Conflict) { Requests::ReserveUnits.call(request: req, unit_ids: [u2.id], actor: world[:tech1]) }
  end

  test "over-allocation is rejected" do
    req = reviewed_request(qty: 1)
    units = [make_unit, make_unit]
    assert_raises(Bbms::QuantityInvariant) do
      Requests::ReserveUnits.call(request: req, unit_ids: units.map(&:id), actor: world[:tech1])
    end
    assert_equal 0, req.reload.active_reserved_quantity
  end

  test "blocked units are hard-blocked from reservation" do
    req = reviewed_request(qty: 2)
    pending = make_unit(screening: "Pending")
    err = assert_raises(Bbms::HardBlock) do
      Requests::ReserveUnits.call(request: req, unit_ids: [pending.id], actor: world[:tech1])
    end
    assert_match(/screening is Pending/, err.message)
  end

  test "technician cannot reserve another bank's unit" do
    req = reviewed_request(qty: 1)
    other = make_unit(bank: world[:bank_b], tech: world[:tech_b])
    assert_raises(Bbms::Forbidden) { Requests::ReserveUnits.call(request: req, unit_ids: [other.id], actor: world[:tech1]) }
  end

  test "issue requires two distinct technicians" do
    req = reviewed_request(qty: 1)
    unit = make_unit
    res = Requests::ReserveUnits.call(request: req, unit_ids: [unit.id], actor: world[:tech1]).first
    issue = Issues::Initiate.call(reservation: res, actor: world[:tech1])

    assert_raises(Bbms::SelfConfirmation) { Issues::Confirm.call(issue: issue, actor: world[:tech1]) }
    assert_raises(Bbms::Forbidden) { Issues::Confirm.call(issue: issue, actor: world[:manager]) }

    Issues::Confirm.call(issue: issue, actor: world[:tech2])
    assert_equal "Issued", unit.reload.state
    assert_equal "Fulfilled", req.reload.state
    assert_equal 1, req.quantity_issued
    assert issue.reload.readonly?
  end

  test "issue is blocked when the unit was quarantined after reservation" do
    req = reviewed_request(qty: 1)
    unit = make_unit
    res = Requests::ReserveUnits.call(request: req, unit_ids: [unit.id], actor: world[:tech1]).first
    issue = Issues::Initiate.call(reservation: res, actor: world[:tech1])
    Inventory::RecordScreening.call(donation: unit.donation, actor: world[:tech1], status: "Failed",
                                    scenario_reference: "s2", correction_reason: "Supplied correction")
    assert_equal "Quarantined", unit.reload.state
    assert_equal "Cancelled", res.reload.state
    assert_equal "Abandoned", issue.reload.state
    assert_raises(Bbms::Conflict) { Issues::Confirm.call(issue: issue, actor: world[:tech2]) }
  end

  test "expired reservation releases a still-valid unit and cannot issue" do
    req = reviewed_request(qty: 1)
    unit = make_unit
    res = Requests::ReserveUnits.call(request: req, unit_ids: [unit.id], actor: world[:tech1]).first
    issue = Issues::Initiate.call(reservation: res, actor: world[:tech1])

    travel 31.minutes do
      assert_equal 1, Requests::ExpireReservations.call
      assert_equal "Expired", res.reload.state
      assert_equal "Available", unit.reload.state
      assert_equal "WaitingForStock", req.reload.state
      assert_raises(Bbms::Conflict) { Issues::Confirm.call(issue: issue, actor: world[:tech2]) }
    end
    assert AuditEvent.exists?(action: "reservation.expired", auditable_id: res.id)
  end

  test "partial issue then cancellation closes as ClosedPartiallyFulfilled" do
    req = reviewed_request(qty: 2)
    u1, u2 = make_unit, make_unit
    r1, r2 = Requests::ReserveUnits.call(request: req, unit_ids: [u1.id, u2.id], actor: world[:tech1])
    Issues::Confirm.call(issue: Issues::Initiate.call(reservation: r1, actor: world[:tech1]), actor: world[:tech2])
    assert_equal "PartiallyIssued", req.reload.state

    Requests::Cancel.request!(request: req, actor: world[:requester], reason: "No longer needed")
    assert_equal "CancellationRequested", req.reload.state
    Requests::Cancel.close!(request: req, actor: world[:manager], reason: "Closed on hospital request")

    assert_equal "ClosedPartiallyFulfilled", req.reload.state
    assert_equal "Issued", u1.reload.state
    assert_equal "Available", u2.reload.state
    assert_equal "Cancelled", r2.reload.state
  end

  test "cancellation before allocation becomes Cancelled" do
    req = make_request
    Requests::Cancel.request!(request: req, actor: world[:requester], reason: "Entered in error")
    assert_equal "Cancelled", req.reload.state
  end
end
