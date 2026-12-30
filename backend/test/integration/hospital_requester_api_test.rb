require "test_helper"

class HospitalRequesterApiTest < ActionDispatch::IntegrationTest
  setup do
    @bank_a = Institution.create!(name: "API Bank A", kind: "blood_bank")
    @bank_b = Institution.create!(name: "API Bank B", kind: "blood_bank")
    @hospital_a = Institution.create!(name: "API Hospital A", kind: "hospital")
    @hospital_b = Institution.create!(name: "API Hospital B", kind: "hospital")
    HospitalBankLink.create!(hospital: @hospital_a, blood_bank: @bank_a)
    HospitalBankLink.create!(hospital: @hospital_b, blood_bank: @bank_b)

    @requester_a = create_user("requester-a@example.test", "hospital_requester", @hospital_a)
    @requester_b = create_user("requester-b@example.test", "hospital_requester", @hospital_b)
    @technician = create_user("technician@example.test", "technician", @bank_a)

    @request_a = create_request(@requester_a, @hospital_a, @bank_a, "API-A")
    @request_b = create_request(@requester_b, @hospital_b, @bank_b, "API-B")
  end

  test "requires authentication and hospital requester role" do
    get "/api/v1/hospital_requester/requests"
    assert_response :unauthorized

    get "/api/v1/hospital_requester/requests", headers: auth_headers(@technician)
    assert_response :forbidden
  end

  test "lists and reads only the current hospital requests" do
    get "/api/v1/hospital_requester/requests", headers: auth_headers(@requester_a)
    assert_response :success
    ids = response.parsed_body.fetch("blood_requests").map { |row| row.fetch("id") }
    assert_includes ids, @request_a.id
    assert_not_includes ids, @request_b.id

    get "/api/v1/hospital_requester/requests/#{@request_b.id}", headers: auth_headers(@requester_a)
    assert_response :not_found
  end

  test "creates one audited request for a repeated idempotency key" do
    payload = {
      blood_request: {
        ward: "Ward 8",
        reference_code: "API-CREATE",
        blood_group: "A+",
        component_type: "red_cells",
        quantity_requested: 2,
        urgency: "high",
        needed_by: 2.days.from_now,
        note: "Synthetic request"
      }
    }
    headers = auth_headers(@requester_a).merge("Idempotency-Key" => "api-create-test")

    assert_difference [ "BloodRequest.count", "AuditEvent.count" ], 1 do
      post "/api/v1/hospital_requester/requests", params: payload, headers: headers, as: :json
      assert_response :created
    end
    first_id = response.parsed_body.dig("blood_request", "id")

    assert_no_difference [ "BloodRequest.count", "AuditEvent.count" ] do
      post "/api/v1/hospital_requester/requests", params: payload, headers: headers, as: :json
      assert_response :success
    end
    assert_equal first_id, response.parsed_body.dig("blood_request", "id")
  end

  test "refuses a needed-by time in the past and patient details" do
    good = { ward: "Ward 8", blood_group: "A+", component_type: "red_cells", quantity_requested: 1, urgency: "high", needed_by: 1.day.from_now }
    { needed_by: 1.hour.ago, note: "Patient name is on the form", ward: "Ward 199012345678" }.each do |field, value|
      assert_no_difference [ "BloodRequest.count", "AuditEvent.count" ] do
        post "/api/v1/hospital_requester/requests", params: { blood_request: good.merge(field => value) },
             headers: auth_headers(@requester_a), as: :json
      end
      assert_response :unprocessable_content
      assert response.parsed_body.fetch("errors").key?(field.to_s), "#{field} has its own message"
    end
  end

  test "cancels unallocated requests and requests cancellation after a partial issue" do
    assert_difference "AuditEvent.count", 1 do
      post "/api/v1/hospital_requester/requests/#{@request_a.id}/cancel",
           params: { reason: "Synthetic test" },
           headers: auth_headers(@requester_a),
           as: :json
      assert_response :success
    end
    assert_equal "cancelled", @request_a.reload.status

    @request_a.update!(status: "partially_issued", quantity_issued: 1)
    post "/api/v1/hospital_requester/requests/#{@request_a.id}/cancel",
         params: { reason: "Synthetic partial cancellation" },
         headers: auth_headers(@requester_a),
         as: :json
    assert_response :success
    assert_equal "cancellation_requested", @request_a.reload.status
    assert_equal 1, @request_a.quantity_issued
  end

  test "requires a cancellation reason without changing the request" do
    assert_no_difference "AuditEvent.count" do
      post "/api/v1/hospital_requester/requests/#{@request_a.id}/cancel",
           params: { reason: "" },
           headers: auth_headers(@requester_a),
           as: :json
      assert_response :unprocessable_entity
    end
    assert_equal "submitted", @request_a.reload.status
  end

  test "returns requester-safe lifecycle history" do
    post "/api/v1/hospital_requester/requests/#{@request_a.id}/cancel",
         params: { reason: "Synthetic history test" },
         headers: auth_headers(@requester_a),
         as: :json
    assert_response :success

    history = response.parsed_body.dig("blood_request", "history")
    assert_equal %w[submitted cancelled], history.map { |entry| entry.fetch("status") }
    assert history.all? { |entry| entry.key?("at") }
  end

  test "returns assigned-bank aggregate stock without unit or donor identifiers" do
    get "/api/v1/hospital_requester/stock?component_type=red_cells",
        headers: auth_headers(@requester_a)
    assert_response :success

    body = response.parsed_body
    assert_equal @bank_a.id, body.dig("assigned_bank", "id")
    assert body.fetch("updated_at").present?
    assert_equal BloodTypes::GROUPS.sort, body.fetch("counts").map { |row| row.fetch("blood_group") }.sort
    assert_not_includes response.body, "unit_code"
    assert_not_includes response.body, "donor"
  end

  test "returns a read-only profile for the current requester institution" do
    second_bank = Institution.create!(name: "API Bank A2", kind: "blood_bank")
    HospitalBankLink.create!(hospital: @hospital_a, blood_bank: second_bank)

    get "/api/v1/hospital_requester/profile", headers: auth_headers(@requester_a)
    assert_response :success
    assert_equal @hospital_a.id, response.parsed_body.dig("hospital", "id")
    assert_equal @bank_a.id, response.parsed_body.dig("assigned_bank", "id")
    assert_equal [ @bank_a.id, second_bank.id ].sort,
                 response.parsed_body.fetch("assigned_banks").pluck("id").sort
    assert_nil response.parsed_body.dig("requester", "password_digest")
  end

  private

  def create_user(email, role, institution)
    User.create!(
      email: email,
      full_name: "Synthetic #{role}",
      role: role,
      institution: institution,
      password: "Password123!"
    )
  end

  def create_request(user, hospital, bank, reference)
    BloodRequest.create!(
      hospital: hospital,
      blood_bank: bank,
      requester: user,
      ward: "Ward Test",
      reference_code: reference,
      blood_group: "O+",
      component_type: "red_cells",
      quantity_requested: 2,
      quantity_reserved: 0,
      quantity_issued: 0,
      urgency: "standard",
      needed_by: 1.day.from_now,
      status: "submitted"
    )
  end

  def auth_headers(user)
    { "Authorization" => "Bearer #{AuthToken.issue(user)}" }
  end
end
