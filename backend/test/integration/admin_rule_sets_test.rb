require "test_helper"

# FR-45 / AC-28: the Admin versions the synthetic rules; activation is audited and history never changes
class AdminRuleSetsTest < ActionDispatch::IntegrationTest
  setup { @admin = auth(users(:admin)) }

  test "only the Admin may see or change rule sets" do
    get "/api/v1/admin/rule_sets", headers: auth(users(:bank_manager))
    assert_response :forbidden
  end

  test "list versions with defaults and limits for the form" do
    get "/api/v1/admin/rule_sets", headers: @admin
    assert_response :success
    assert_equal [1], json["rule_sets"].map { |r| r["version"] }
    assert_equal({ "min" => 1, "max" => 60 }, json["limits"]["expiry_warning_days"])
  end

  test "a new draft copies the active version, then can be edited" do
    post "/api/v1/admin/rule_sets", headers: @admin, as: :json, params: { rule_set: { label: "Shorter platelets" } }
    assert_response :created
    draft = json["rule_set"]
    assert_equal [2, "draft"], [draft["version"], draft["status"]]
    assert_equal rule_sets(:active).settings, draft["settings"]
    assert_equal "rule_set.created", last_audit.action

    settings = draft["settings"].deep_dup
    settings["expiry_days"]["platelets"] = "4" # as typed in a form
    patch "/api/v1/admin/rule_sets/#{draft['id']}", headers: @admin, as: :json, params: { rule_set: { settings: settings } }
    assert_response :success
    assert_equal 4, json["rule_set"]["settings"]["expiry_days"]["platelets"]
  end

  test "a bad value is refused with a clear message (422)" do
    post "/api/v1/admin/rule_sets", headers: @admin, as: :json, params: { rule_set: { label: "Bad" } }
    id = json["rule_set"]["id"]
    patch "/api/v1/admin/rule_sets/#{id}", headers: @admin, as: :json,
                                           params: { rule_set: { settings: { "expiry_warning_days" => "500" } } }
    assert_response :unprocessable_content
    assert json["errors"]["base"].any? { |m| m.include?("from 1 to 60") }
  end

  test "the active version cannot be edited (422)" do
    patch "/api/v1/admin/rule_sets/#{rule_sets(:active).id}", headers: @admin, as: :json, params: { rule_set: { label: "Changed" } }
    assert_response :unprocessable_content
  end

  test "activate: reason required, previous version retired, audited (AC-28)" do
    post "/api/v1/admin/rule_sets", headers: @admin, as: :json, params: { rule_set: { label: "v2" } }
    id = json["rule_set"]["id"]

    post "/api/v1/admin/rule_sets/#{id}/activate", headers: @admin, as: :json, params: { reason: "" }
    assert_response :unprocessable_content

    post "/api/v1/admin/rule_sets/#{id}/activate", headers: @admin, as: :json, params: { reason: "New synthetic demo values" }
    assert_response :success
    assert_equal "active", json["rule_set"]["status"]
    assert_equal "retired", rule_sets(:active).reload.status
    assert_equal id, RuleSet.current!.id
    assert_equal "rule_set.activated", last_audit.action
    assert_equal({ "from" => 1, "to" => 2 }, last_audit.details["version"])
  end

  test "a draft can be deleted, the active one cannot" do
    post "/api/v1/admin/rule_sets", headers: @admin, as: :json, params: { rule_set: { label: "Throw away" } }
    id = json["rule_set"]["id"]
    delete "/api/v1/admin/rule_sets/#{id}", headers: @admin
    assert_response :no_content
    assert_equal "rule_set.draft_deleted", last_audit.action

    delete "/api/v1/admin/rule_sets/#{rule_sets(:active).id}", headers: @admin
    assert_response :unprocessable_content
  end
end
