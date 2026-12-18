require "test_helper"

# FR-43: the audit log is read-only and reading it is recorded
class AdminAuditEventsTest < ActionDispatch::IntegrationTest
  setup do
    @admin = auth(users(:admin))
    Audit.record!(actor: users(:admin), action: "user.disabled", entity: users(:donor), reason: "Test reason")
    Audit.record!(actor: users(:donor), action: "access.denied", outcome: "denied")
  end

  test "only the admin can read it" do
    get "/api/v1/admin/audit_events", headers: auth(users(:bank_manager))
    assert_response :forbidden
  end

  test "newest first, with filters, and the read itself is recorded" do
    assert_difference "AuditEvent.count", 1 do
      get "/api/v1/admin/audit_events", headers: @admin
    end
    assert_response :success
    assert_equal "access.denied", json["audit_events"].first["action"]
    assert_equal "audit.viewed", last_audit.action

    get "/api/v1/admin/audit_events", params: { action_prefix: "user." }, headers: @admin
    assert_equal ["user.disabled"], json["audit_events"].map { |e| e["action"] }
    assert_equal "Test reason", json["audit_events"].first["reason"]

    get "/api/v1/admin/audit_events", params: { outcome: "denied" }, headers: @admin
    assert json["audit_events"].all? { |e| e["outcome"] == "denied" }
  end

  test "a wrong date gives 400" do
    get "/api/v1/admin/audit_events", params: { from: "yesterday" }, headers: @admin
    assert_response :bad_request
  end

  test "there is no way to change or delete audit rows through the API" do
    assert_raises(ActionController::RoutingError) do
      Rails.application.routes.recognize_path("/api/v1/admin/audit_events/1", method: :delete)
    end
  end

end

class AdminStatsTest < ActionDispatch::IntegrationTest
  test "admin gets the dashboard counts; others get 403" do
    get "/api/v1/admin/stats", headers: auth(users(:admin))
    assert_response :success
    assert_equal User.count, json["users"]["total"]
    assert_equal 1, json["users"]["disabled"]
    assert_equal 2, json["users"]["by_role"]["technician"]
    assert_equal 2, json["institutions"]["blood_banks"] # closed_bank is inactive
    assert_equal 1, json["institutions"]["links"]

    get "/api/v1/admin/stats", headers: auth(users(:bank_manager))
    assert_response :forbidden
  end
end
