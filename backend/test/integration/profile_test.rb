require "test_helper"

# P3: every role can see and edit its OWN profile and change its password
class ProfileTest < ActionDispatch::IntegrationTest
  TINY_PNG = "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==".freeze

  setup { @tech = auth(users(:technician)) }

  def change_password(headers, current:, new_password: "Changed#2027", confirm: nil)
    patch "/api/v1/profile/password", headers: headers, as: :json, params: {
      password_change: { current_password: current, password: new_password, password_confirmation: confirm || new_password }
    }
  end

  # ---------- Read ----------
  test "not logged in → 401" do
    get "/api/v1/profile"
    assert_response :unauthorized
  end

  test "every role sees only its own profile" do
    %i[donor technician requester admin].each do |name|
      get "/api/v1/profile", headers: auth(users(name))
      assert_response :success
      assert_equal users(name).email, json["profile"]["email"]
      assert_nil json["profile"]["password_digest"]
    end
  end

  # ---------- Update ----------
  test "update name and bio (audited)" do
    patch "/api/v1/profile", headers: @tech, as: :json,
          params: { profile: { full_name: "Test Technician Renamed", bio: "Night shift, Colombo." } }
    assert_response :success
    assert_equal "Night shift, Colombo.", json["profile"]["bio"]
    assert_equal "profile.updated", last_audit.action
    assert_equal({ "from" => nil, "to" => "Night shift, Colombo." }, last_audit.details["bio"])
  end

  test "email, role and institution cannot be changed here" do
    patch "/api/v1/profile", headers: @tech, as: :json,
          params: { profile: { full_name: "Same", email: "new@bbms.test", role: "admin", institution_id: institutions(:kandy_bank).id } }
    assert_response :success
    tech = users(:technician).reload
    assert_equal "technician@bbms.test", tech.email
    assert tech.technician?
    assert_equal institutions(:colombo_bank), tech.institution
  end

  test "a bio longer than 500 characters is refused" do
    patch "/api/v1/profile", headers: @tech, as: :json, params: { profile: { bio: "x" * 501 } }
    assert_response :unprocessable_content
  end

  test "upload, show and remove a profile picture" do
    patch "/api/v1/profile", headers: @tech, as: :json, params: { profile: { avatar: TINY_PNG } }
    assert_response :success
    assert_equal "updated", last_audit.details["avatar"]
    assert_not_includes last_audit.details.to_json, "base64" # the image itself is never in the audit log

    get "/api/v1/auth/me", headers: @tech
    assert_equal TINY_PNG, json["user"]["avatar"]

    patch "/api/v1/profile", headers: @tech, as: :json, params: { profile: { avatar: "" } }
    assert_response :success
    assert_nil json["profile"]["avatar"]
  end

  test "only real images are accepted as a picture (no links, no SVG)" do
    ["https://example.com/me.png", "data:image/svg+xml;base64,PHN2Zz4="].each do |bad|
      patch "/api/v1/profile", headers: @tech, as: :json, params: { profile: { avatar: bad } }
      assert_response :unprocessable_content
    end
  end

  test "admin lists never carry the pictures (they are large)" do
    users(:donor).update!(avatar: TINY_PNG)
    get "/api/v1/admin/users", headers: auth(users(:admin))
    donor = json["users"].find { |u| u["email"] == "donor@bbms.test" }
    assert donor["has_avatar"]
    assert_nil donor["avatar"]
  end

  # ---------- Change password ----------
  test "wrong current password → 422" do
    change_password @tech, current: "wrong-password"
    assert_response :unprocessable_content
    assert json["errors"]["current_password"].present?
  end

  test "new password must differ, be 8+ characters and match the confirmation" do
    change_password @tech, current: PASSWORD, new_password: PASSWORD
    assert_response :unprocessable_content

    change_password @tech, current: PASSWORD, new_password: "short"
    assert_response :unprocessable_content

    change_password @tech, current: PASSWORD, confirm: "Different#2027"
    assert_response :unprocessable_content
  end

  test "change password: new token works, other logins end, old password fails" do
    other_device = auth(users(:technician))
    change_password @tech, current: PASSWORD
    assert_response :success
    new_token = { "Authorization" => "Bearer #{json["token"]}" }
    assert_equal "user.password_changed", last_audit.action

    get "/api/v1/auth/me", headers: new_token
    assert_response :success
    get "/api/v1/auth/me", headers: other_device
    assert_response :unauthorized

    post "/api/v1/auth/login", params: { email: "technician@bbms.test", password: PASSWORD }, as: :json
    assert_response :unauthorized
    post "/api/v1/auth/login", params: { email: "technician@bbms.test", password: "Changed#2027" }, as: :json
    assert_response :created
  end

  test "the 6th password attempt in 10 minutes is blocked (429)" do
    5.times { change_password @tech, current: "wrong-password" }
    change_password @tech, current: PASSWORD
    assert_response :too_many_requests
  end
end
