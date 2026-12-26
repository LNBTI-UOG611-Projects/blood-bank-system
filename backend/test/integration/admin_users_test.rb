require "test_helper"

# FR-02 / FR-42 / AC-02: the Admin manages accounts; nobody else can
class AdminUsersTest < ActionDispatch::IntegrationTest
  setup { @admin = auth(users(:admin)) }

  # ---------- Who may use these pages ----------
  test "every non-admin role is refused (403) and the attempt is recorded" do
    %i[donor technician requester bank_manager].each do |name|
      get "/api/v1/admin/users", headers: auth(users(name))
      assert_response :forbidden, "#{name} should get 403"
    end
    assert_equal "access.denied", last_audit.action
    assert_equal "denied", last_audit.outcome
  end

  test "not logged in gets 401" do
    get "/api/v1/admin/users"
    assert_response :unauthorized
  end

  # ---------- Read ----------
  test "admin lists users with page information" do
    get "/api/v1/admin/users", headers: @admin
    assert_response :success
    assert_equal User.count, json["meta"]["total"]
    assert json["users"].first.key?("active")
  end

  test "per_page asks for shorter pages (1-100); anything else keeps the default 20" do
    get "/api/v1/admin/users", params: { per_page: 2, page: 2 }, headers: @admin
    assert_equal 2, json["users"].size
    assert_equal [2, 2, (User.count / 2.0).ceil], json["meta"].values_at("page", "per_page", "pages")

    get "/api/v1/admin/users", params: { per_page: 5000 }, headers: @admin
    assert_equal 20, json["meta"]["per_page"], "too big = default, so nobody can pull the whole table in one go"
  end

  test "admin filters by role, status and search text" do
    get "/api/v1/admin/users", params: { role: "technician" }, headers: @admin
    assert_equal 2, json["users"].size

    get "/api/v1/admin/users", params: { status: "disabled" }, headers: @admin
    assert_equal ["disabled@bbms.test"], json["users"].map { |u| u["email"] }

    get "/api/v1/admin/users", params: { q: "kandy" }, headers: @admin
    assert_equal ["kandy.technician@bbms.test"], json["users"].map { |u| u["email"] }
  end

  test "unknown user id gives 404" do
    get "/api/v1/admin/users/999999", headers: @admin
    assert_response :not_found
  end

  # ---------- Create ----------
  test "admin creates a staff account and the temporary password works once" do
    assert_difference "User.count", 1 do
      post "/api/v1/admin/users", headers: @admin, as: :json, params: {
        user: { email: "new.tech@bbms.test", full_name: "Test New Tech", role: "technician",
                institution_id: institutions(:kandy_bank).id }
      }
    end
    assert_response :created
    password = json["temporary_password"]
    assert password.start_with?("Bb-")
    assert_equal "user.created", last_audit.action
    assert_not_includes last_audit.details.to_json, password # never stored in the audit log

    post "/api/v1/auth/login", params: { email: "new.tech@bbms.test", password: password }, as: :json
    assert_response :created
  end

  test "staff without the right institution is refused (422)" do
    post "/api/v1/admin/users", headers: @admin, as: :json,
         params: { user: { email: "no.bank@bbms.test", full_name: "Test", role: "technician" } }
    assert_response :unprocessable_content
    assert json["errors"]["institution"].present?
  end

  test "an admin cannot set a password or active flag directly" do
    post "/api/v1/admin/users", headers: @admin, as: :json, params: {
      user: { email: "sneaky@bbms.test", full_name: "Test", role: "donor", password: "MyOwnPass1", active: false }
    }
    assert_response :created
    assert User.find_by(email: "sneaky@bbms.test").active?
    post "/api/v1/auth/login", params: { email: "sneaky@bbms.test", password: "MyOwnPass1" }, as: :json
    assert_response :unauthorized
  end

  # ---------- Update ----------
  test "changing a role logs that person out everywhere" do
    old_token = auth(users(:technician))
    patch "/api/v1/admin/users/#{users(:technician).id}", headers: @admin, as: :json,
          params: { user: { role: "camp_manager" } }
    assert_response :success
    assert_equal "camp_manager", json["user"]["role"]
    assert_equal "user.role_changed", last_audit.action
    assert_equal({ "from" => "technician", "to" => "camp_manager" }, last_audit.details["role"])

    get "/api/v1/auth/me", headers: old_token
    assert_response :unauthorized
  end

  test "changing only the name does NOT log the person out" do
    token = auth(users(:donor))
    patch "/api/v1/admin/users/#{users(:donor).id}", headers: @admin, as: :json,
          params: { user: { full_name: "Test Donor Renamed" } }
    assert_response :success
    assert_equal "user.updated", last_audit.action
    get "/api/v1/auth/me", headers: token
    assert_response :success
  end

  test "the admin cannot change their own role" do
    patch "/api/v1/admin/users/#{users(:admin).id}", headers: @admin, as: :json, params: { user: { role: "donor" } }
    assert_response :unprocessable_content
    assert users(:admin).reload.admin?
  end

  # ---------- Disable / enable ("soft delete") ----------
  test "disable needs a reason" do
    post "/api/v1/admin/users/#{users(:donor).id}/disable", headers: @admin, params: { reason: "" }, as: :json
    assert_response :unprocessable_content
    assert users(:donor).reload.active?
  end

  test "disable with a reason: the person is blocked and the reason is audited" do
    post "/api/v1/admin/users/#{users(:donor).id}/disable", headers: @admin,
         params: { reason: "Test: left the programme" }, as: :json
    assert_response :success
    assert_not json["user"]["active"]
    assert_equal "Test: left the programme", last_audit.reason

    post "/api/v1/auth/login", params: { email: "donor@bbms.test", password: PASSWORD }, as: :json
    assert_response :unauthorized
  end

  test "the admin cannot disable their own account" do
    post "/api/v1/admin/users/#{users(:admin).id}/disable", headers: @admin, params: { reason: "test" }, as: :json
    assert_response :unprocessable_content
  end

  test "enable brings a disabled account back" do
    post "/api/v1/admin/users/#{users(:disabled).id}/enable", headers: @admin
    assert_response :success
    post "/api/v1/auth/login", params: { email: "disabled@bbms.test", password: PASSWORD }, as: :json
    assert_response :created
  end

  # ---------- Reset password ----------
  test "reset gives a NEW password; the old one and old logins stop working" do
    old_token = auth(users(:requester))
    post "/api/v1/admin/users/#{users(:requester).id}/reset_password", headers: @admin
    assert_response :success
    new_password = json["temporary_password"]

    post "/api/v1/auth/login", params: { email: "requester@bbms.test", password: PASSWORD }, as: :json
    assert_response :unauthorized
    post "/api/v1/auth/login", params: { email: "requester@bbms.test", password: new_password }, as: :json
    assert_response :created
    get "/api/v1/auth/me", headers: old_token
    assert_response :unauthorized
  end
end
