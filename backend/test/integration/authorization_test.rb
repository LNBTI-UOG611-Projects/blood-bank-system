require "test_helper"

# AC-01–AC-05, AC-22: authentication, role and institution boundaries at the API.
class AuthorizationTest < ActionDispatch::IntegrationTest
  test "login, me, and logout revokes the token" do
    post "/api/v1/auth/login", params: { email: world[:tech1].email, password: World::PASSWORD }
    assert_response :success
    headers = { "Authorization" => "Bearer #{json['token']}" }
    get "/api/v1/auth/me", headers: headers
    assert_response :success
    delete "/api/v1/auth/logout", headers: headers
    get "/api/v1/auth/me", headers: headers
    assert_response :unauthorized
  end

  test "disabled account loses access on its next operation" do
    headers = auth_headers(world[:tech1])
    world[:tech1].disable!(actor: world[:admin])
    get "/api/v1/dashboard", headers: headers
    assert_response :unauthorized
  end

  test "hospital sees aggregate stock only, never unit ids or screening" do
    make_unit
    get "/api/v1/stock", params: { blood_bank_id: world[:bank_a].id }, headers: auth_headers(world[:requester])
    assert_response :success
    body = response.body
    refute_match(/unit_code|screening|donor/, body)
    assert json["rows"].any? { |r| r["available"] == 1 }
  end

  test "hospital cannot view stock of a bank that does not serve it" do
    get "/api/v1/stock", params: { blood_bank_id: world[:bank_b].id }, headers: auth_headers(world[:requester])
    assert_response :not_found
  end

  test "hospital request view excludes reservations and unit detail" do
    req = reviewed_request(qty: 1)
    Requests::ReserveUnits.call(request: req, unit_ids: [make_unit.id], actor: world[:tech1])
    get "/api/v1/hospital_requests/#{req.id}", headers: auth_headers(world[:requester])
    assert_response :success
    refute json.key?("reservations")
    refute_match(/unit_code/, response.body)
    assert_equal 1, json["active_reserved"]
  end

  test "another hospital's request is not found" do
    req = make_request
    get "/api/v1/hospital_requests/#{req.id}", headers: auth_headers(world[:requester_2])
    assert_response :not_found
  end

  test "technician from another bank cannot read a unit by direct id" do
    unit = make_unit
    get "/api/v1/blood_units/#{unit.id}", headers: auth_headers(world[:tech_b])
    assert_response :not_found
    assert AuditEvent.exists?(action: "scope.denied")
  end

  test "roles are denied actions outside their permissions" do
    denied = {
      world[:donor_user] => [:get, "/api/v1/blood_units"],
      world[:sponsor_user] => [:get, "/api/v1/hospital_requests"],
      world[:requester] => [:get, "/api/v1/donors"],
      world[:camp_mgr] => [:get, "/api/v1/blood_units"],
      world[:mo] => [:post, "/api/v1/blood_units"],
      world[:manager] => [:get, "/api/v1/admin/users"],
      world[:admin] => [:get, "/api/v1/blood_units"],
      world[:tech1] => [:post, "/api/v1/camps"]
    }
    denied.each do |user, (verb, path)|
      send(verb, path, headers: auth_headers(user))
      assert_response :forbidden, "#{user.role} should be denied #{verb} #{path}"
    end
  end

  test "donor sees only their own profile" do
    get "/api/v1/me/donor", headers: auth_headers(world[:donor_user])
    assert_response :success
    assert_equal world[:donor].id, json["id"]
    get "/api/v1/donors/#{world[:donor].id}", headers: auth_headers(world[:donor_user])
    assert_response :forbidden
  end

  test "admin cannot change own role" do
    patch "/api/v1/admin/users/#{world[:admin].id}", params: { user: { role: "technician" } }, headers: auth_headers(world[:admin])
    assert_response :forbidden
  end

  test "audit reads are themselves audited" do
    get "/api/v1/admin/audit_events", headers: auth_headers(world[:admin])
    assert_response :success
    assert AuditEvent.exists?(action: "audit.viewed", actor_id: world[:admin].id)
  end
end
