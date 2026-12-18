require "test_helper"

# FR-01 / FR-02 / AC-01: login, logout, who-am-I, register
class AuthTest < ActionDispatch::IntegrationTest
  def login(email, password = PASSWORD)
    post "/api/v1/auth/login", params: { email: email, password: password }, as: :json
  end

  test "correct email and password logs in (201) and returns a token" do
    login "technician@bbms.test"
    assert_response :created
    assert json["token"].present?
    assert_equal "technician", json["user"]["role"]
    assert_equal "Colombo Blood Bank (test)", json["user"]["institution"]["name"]
    assert_nil json["user"]["password_digest"]
    assert_equal "auth.login", last_audit.action
  end

  test "email is not case sensitive" do
    login "TECHNICIAN@bbms.test"
    assert_response :created
  end

  test "wrong password is refused (401) and recorded" do
    login "technician@bbms.test", "wrong-password"
    assert_response :unauthorized
    assert_equal "Invalid email or password", json["error"]
    assert_equal "auth.login_failed", last_audit.action
    assert_equal "failure", last_audit.outcome
  end

  test "unknown email gets the SAME answer as a wrong password" do
    login "nobody@bbms.test"
    assert_response :unauthorized
    assert_equal "Invalid email or password", json["error"]
  end

  test "a disabled account cannot log in" do
    login "disabled@bbms.test"
    assert_response :unauthorized
  end

  test "the 6th login attempt in a minute is blocked (429)" do
    5.times { login "technician@bbms.test", "wrong-password" }
    login "technician@bbms.test"
    assert_response :too_many_requests
  end

  test "who-am-I works with a token and fails without one" do
    get "/api/v1/auth/me", headers: auth(users(:donor))
    assert_response :success
    assert_equal "donor@bbms.test", json["user"]["email"]

    get "/api/v1/auth/me"
    assert_response :unauthorized

    get "/api/v1/auth/me", headers: { "Authorization" => "Bearer not-a-real-token" }
    assert_response :unauthorized
  end

  test "after logout the old token stops working" do
    headers = auth(users(:donor))
    delete "/api/v1/auth/logout", headers: headers
    assert_response :no_content

    get "/api/v1/auth/me", headers: headers
    assert_response :unauthorized
  end

  test "a disabled user's existing token stops working at once" do
    headers = auth(users(:technician))
    users(:technician).disable!
    get "/api/v1/auth/me", headers: headers
    assert_response :unauthorized
  end

  test "health is public" do
    get "/api/v1/health"
    assert_response :success
  end
end

class RegistrationTest < ActionDispatch::IntegrationTest
  def register(role:, email: "new.donor@bbms.test")
    post "/api/v1/auth/register", as: :json, params: {
      user: { full_name: "Test New Person", email: email, password: PASSWORD, password_confirmation: PASSWORD, role: role }
    }
  end

  test "a donor can register and is logged in straight away" do
    assert_difference "User.count", 1 do
      register(role: "donor")
    end
    assert_response :created
    assert json["token"].present?
    assert_equal "user.registered", last_audit.action
  end

  test "a sponsor can register" do
    register(role: "sponsor", email: "new.sponsor@bbms.test")
    assert_response :created
  end

  test "nobody can register as staff or admin (FR-02)" do
    %w[admin technician bank_manager].each do |role|
      assert_no_difference("User.count") { register(role: role, email: "#{role}.new@bbms.test") }
      assert_response :unprocessable_content
    end
  end

  test "an email that is already used is refused (422)" do
    register(role: "donor", email: "donor@bbms.test")
    assert_response :unprocessable_content
    assert_includes json["errors"]["email"].join, "already been taken"
  end
end
