require "test_helper"
require_relative "../support/inventory_test_data"

# Blood Bank Manager: own bank only (FR-03), dashboard (FR-18/41), priority (FR-29), release (FR-33)
class BankManagerTest < ActionDispatch::IntegrationTest
  include InventoryTestData

  setup { @manager = auth(users(:bank_manager)) }

  test "other roles are refused (403)" do
    get "/api/v1/bank_manager/dashboard", headers: auth(users(:technician))
    assert_response :forbidden
    assert_equal "access.denied", last_audit.action
  end

  test "a manager of a switched-off bank is refused (403)" do
    colombo_bank.update_column(:active, false)
    get "/api/v1/bank_manager/dashboard", headers: @manager
    assert_response :forbidden
  end

  test "dashboard counts only valid units of the manager's OWN bank" do
    make_unit(group: "O-", component: "red_cells")
    make_unit(group: "O-", component: "plasma")
    make_unit(group: "O-", status: "pending_screening", screening: "pending")
    make_unit(group: "O-", status: "available", expires_at: 1.minute.ago, collected_at: 3.days.ago) # not swept yet
    make_unit(bank: kandy_bank, group: "O-")

    get "/api/v1/bank_manager/dashboard", headers: @manager
    assert_response :success
    assert_equal({ "whole_blood" => 0, "red_cells" => 1, "plasma" => 1, "platelets" => 0 }, json["stock"]["counts"]["O-"])
    assert_equal 2, json["stock"]["total_available"]
    assert_equal 1, json["rule_set"]["version"]
    low = json["warnings"]["low_stock"].find { |w| w["blood_group"] == "O-" }
    assert_equal({ "blood_group" => "O-", "available" => 2, "threshold" => 5 }, low)
    assert_equal 7, json["donations_last_7_days"].size
    assert_not json["demo_data"]
  end

  test "without an active rule set, warnings are off (fail closed) but stock still shows" do
    make_unit
    rule_sets(:active).update_column(:status, "retired")
    get "/api/v1/bank_manager/dashboard", headers: @manager
    assert_response :success
    assert_nil json["warnings"]["low_stock"]
    assert_nil json["rule_set"]
    assert_equal 1, json["stock"]["total_available"]
  end

  test "expiring units show in the warning list and the expiring filter" do
    soon = make_unit(expires_at: 2.days.from_now)
    make_unit(expires_at: 30.days.from_now)
    get "/api/v1/bank_manager/dashboard", headers: @manager
    assert_equal [soon.unit_code], json["warnings"]["expiring_units"].map { |u| u["unit_code"] }

    get "/api/v1/bank_manager/blood_units", params: { expiring: "1" }, headers: @manager
    assert_equal [soon.id], json["blood_units"].map { |u| u["id"] }
  end

  test "inventory list: own bank, filters, FEFO order" do
    later = make_unit(group: "A+", expires_at: 9.days.from_now)
    sooner = make_unit(group: "A+", expires_at: 4.days.from_now)
    make_unit(group: "B+")
    make_unit(bank: kandy_bank, group: "A+")

    get "/api/v1/bank_manager/blood_units", params: { blood_group: "A+", status: "available" }, headers: @manager
    assert_response :success
    assert_equal [sooner.id, later.id], json["blood_units"].map { |u| u["id"] }
    assert_equal 2, json["meta"]["total"]
  end

  test "request queue: own bank, high first, positions" do
    standard = make_request(urgency: "standard", minutes_ago: 60)
    high = make_request(urgency: "high", minutes_ago: 5)
    make_request(status: "fulfilled")
    make_request(bank: kandy_bank, urgency: "high", minutes_ago: 120)

    get "/api/v1/bank_manager/blood_requests", headers: @manager
    assert_response :success
    assert_equal [high.id, standard.id], json["blood_requests"].map { |r| r["id"] }
    assert_equal [1, 2], json["blood_requests"].map { |r| r["queue_position"] }
    assert_equal 60, json["blood_requests"].last["waiting_minutes"]
  end

  test "change priority: reason required, moves to the end of the new tier, audited (FR-29)" do
    first_high = make_request(urgency: "high", minutes_ago: 30)
    standard = make_request(urgency: "standard", minutes_ago: 90)

    post "/api/v1/bank_manager/blood_requests/#{standard.id}/change_priority", headers: @manager, as: :json,
                                                                                params: { urgency: "high", reason: "" }
    assert_response :unprocessable_content

    post "/api/v1/bank_manager/blood_requests/#{standard.id}/change_priority", headers: @manager, as: :json,
                                                                                params: { urgency: "high", reason: "Theatre called again" }
    assert_response :success
    assert_equal "high", json["blood_request"]["urgency"]
    assert_equal({ "from" => "standard", "to" => "high" }, last_audit.details["urgency"])
    assert_equal "Theatre called again", last_audit.reason
    assert_equal [first_high.id, standard.id], BloodRequest.for_bank(colombo_bank.id).in_queue.queue_order.ids
  end

  test "priority cannot change on a finished request or another bank's request" do
    done = make_request(status: "fulfilled")
    post "/api/v1/bank_manager/blood_requests/#{done.id}/change_priority", headers: @manager, as: :json,
                                                                            params: { urgency: "high", reason: "Too late now" }
    assert_response :unprocessable_content

    other = make_request(bank: kandy_bank)
    post "/api/v1/bank_manager/blood_requests/#{other.id}/change_priority", headers: @manager, as: :json,
                                                                             params: { urgency: "high", reason: "Not mine" }
    assert_response :not_found
  end

  test "release a valid reservation: unit back to available, request recalculated, audited (FR-33)" do
    request = make_request(qty: 2, status: "under_review")
    unit = make_unit
    reservation = make_reservation(request, unit)
    assert_equal "partially_reserved", request.reload.status

    get "/api/v1/bank_manager/reservations", headers: @manager
    assert_equal [reservation.id], json["reservations"].map { |r| r["id"] }

    post "/api/v1/bank_manager/reservations/#{reservation.id}/release", headers: @manager, as: :json, params: { reason: "" }
    assert_response :unprocessable_content

    post "/api/v1/bank_manager/reservations/#{reservation.id}/release", headers: @manager, as: :json,
                                                                          params: { reason: "Ward asked to wait" }
    assert_response :success
    assert_equal "cancelled", reservation.reload.status
    assert_equal "available", unit.reload.status
    assert_equal [0, "waiting_for_stock"], [request.reload.quantity_reserved, request.status]
    assert_equal "reservation.released", last_audit.action

    post "/api/v1/bank_manager/reservations/#{reservation.id}/release", headers: @manager, as: :json,
                                                                          params: { reason: "Second time" }
    assert_response :unprocessable_content
  end

  test "releasing the last reservation of a cancellation request closes it" do
    request = make_request(qty: 1, status: "under_review")
    reservation = make_reservation(request, make_unit)
    request.update!(status: "cancellation_requested")

    post "/api/v1/bank_manager/reservations/#{reservation.id}/release", headers: @manager, as: :json,
                                                                          params: { reason: "Hospital cancelled" }
    assert_response :success
    assert_equal "cancelled", request.reload.status
  end

  test "a unit that expired while reserved becomes expired, never available" do
    request = make_request(qty: 1, status: "under_review")
    unit = make_unit(expires_at: 2.minutes.from_now)
    reservation = make_reservation(request, unit)
    travel 5.minutes do
      post "/api/v1/bank_manager/reservations/#{reservation.id}/release", headers: @manager, as: :json,
                                                                            params: { reason: "Expired on the shelf" }
      assert_response :success
      assert_equal "expired", unit.reload.status
    end
  end

  test "bank activity shows only this bank's events and the view is audited" do
    Audit.record!(actor: users(:technician), action: "unit.registered")
    Audit.record!(actor: users(:kandy_technician), action: "unit.registered")
    get "/api/v1/bank_manager/audit_events", headers: @manager
    assert_response :success
    assert_equal [users(:technician).email], json["audit_events"].map { |e| e["actor"]["email"] }.uniq
    assert_nil json["audit_events"].first["ip_address"]
    assert_equal "audit.viewed", last_audit.action
  end
end
