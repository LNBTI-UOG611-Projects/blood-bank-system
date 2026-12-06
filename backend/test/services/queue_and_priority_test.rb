require "test_helper"

# AC-14, AC-15, FR-04: queue order, priority override, request validation.
class QueueAndPriorityTest < ActiveSupport::TestCase
  test "High precedes Standard, FIFO within tier" do
    s1 = travel_to(3.minutes.ago) { make_request(urgency: "Standard") }
    h1 = travel_to(2.minutes.ago) { make_request(urgency: "High") }
    s2 = travel_to(1.minute.ago) { make_request(urgency: "Standard") }
    assert_equal [h1, s1, s2].map(&:id), HospitalRequest.queue_order.pluck(:id)
  end

  test "manager override is audited and enters the end of the new tier" do
    h1 = travel_to(5.minutes.ago) { make_request(urgency: "High") }
    s1 = travel_to(4.minutes.ago) { make_request(urgency: "Standard") }
    h2 = travel_to(3.minutes.ago) { make_request(urgency: "High") }

    assert_raises(Bbms::Forbidden) { Requests::ChangePriority.call(request: s1, actor: world[:tech1], urgency: "High", reason: "x") }
    assert_raises(Bbms::Error) { Requests::ChangePriority.call(request: s1, actor: world[:manager], urgency: "High", reason: "") }

    Requests::ChangePriority.call(request: s1, actor: world[:manager], urgency: "High", reason: "Supervisor call (synthetic)")
    assert_equal [h1, h2, s1].map(&:id), HospitalRequest.queue_order.pluck(:id)
    event = AuditEvent.find_by!(action: "request.priority_changed", auditable_id: s1.id)
    assert_equal({ "from" => "Standard", "to" => "High" }, event.changeset)
  end

  test "zero, negative and fractional quantities are rejected" do
    [0, -1, 1.5].each do |qty|
      assert_raises(ActiveRecord::RecordInvalid) { make_request(qty: qty) }
    end
  end

  test "patient identifiers in notes are rejected" do
    err = assert_raises(ActiveRecord::RecordInvalid) do
      Requests::Submit.call(requester: world[:requester], attrs: {
        blood_bank_id: world[:bank_a].id, blood_group: "O+", component: "RedCells",
        quantity_requested: 1, urgency: "High", note: "Patient name: Synthetic Person"
      })
    end
    assert_match(/patient/i, err.message)
  end

  test "hospital cannot request from a bank that does not serve it" do
    assert_raises(ActiveRecord::RecordInvalid) { make_request(bank: world[:bank_b]) }
  end

  test "idempotency key returns the same logical request" do
    attrs = { blood_bank_id: world[:bank_a].id, blood_group: "O+", component: "RedCells", quantity_requested: 1, urgency: "High" }
    a = Requests::Submit.call(requester: world[:requester], attrs: attrs, idempotency_key: "k1")
    b = Requests::Submit.call(requester: world[:requester], attrs: attrs, idempotency_key: "k1")
    assert_equal a.id, b.id
  end
end
