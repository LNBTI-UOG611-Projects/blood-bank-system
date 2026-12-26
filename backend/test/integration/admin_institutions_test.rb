require "test_helper"

# FR-02 / FR-25: blood banks, hospitals and hospital ↔ bank links
class AdminInstitutionsTest < ActionDispatch::IntegrationTest
  setup { @admin = auth(users(:admin)) }

  test "non-admins are refused (403)" do
    get "/api/v1/admin/institutions", headers: auth(users(:technician))
    assert_response :forbidden
    get "/api/v1/admin/hospital_bank_links", headers: auth(users(:bank_manager))
    assert_response :forbidden
  end

  test "list, filter by kind and search" do
    get "/api/v1/admin/institutions", headers: @admin
    assert_response :success
    assert_equal Institution.count, json["institutions"].size
    colombo = json["institutions"].find { |i| i["name"] == "Colombo Blood Bank (test)" }
    assert_equal 2, colombo["active_staff"] # technician + bank manager

    get "/api/v1/admin/institutions", params: { kind: "hospital" }, headers: @admin
    assert json["institutions"].all? { |i| i["kind"] == "hospital" }

    get "/api/v1/admin/institutions", params: { q: "kandy" }, headers: @admin
    assert_equal 2, json["institutions"].size
  end

  test "create a blood bank (audited)" do
    post "/api/v1/admin/institutions", headers: @admin, as: :json, params: {
      institution: { name: "Matara Blood Bank (test)", kind: "blood_bank", district: "Matara", bank_type: "hospital_bank" }
    }
    assert_response :created
    assert_equal "institution.created", last_audit.action
  end

  test "a hospital with a bank type is refused (422)" do
    post "/api/v1/admin/institutions", headers: @admin, as: :json,
         params: { institution: { name: "Wrong Hospital", kind: "hospital", bank_type: "cluster_centre" } }
    assert_response :unprocessable_content
  end

  test "edit details, but kind is ignored" do
    bank = institutions(:kandy_bank)
    patch "/api/v1/admin/institutions/#{bank.id}", headers: @admin, as: :json,
          params: { institution: { phone: "0819999999", kind: "hospital" } }
    assert_response :success
    assert_equal "0819999999", bank.reload.phone
    assert_equal "blood_bank", bank.kind
    assert_equal({ "from" => "0810000001", "to" => "0819999999" }, last_audit.details["phone"])
  end

  test "a bank with active staff cannot be switched off" do
    post "/api/v1/admin/institutions/#{institutions(:colombo_bank).id}/deactivate", headers: @admin,
         params: { reason: "test" }, as: :json
    assert_response :unprocessable_content
    assert_match "active staff", json["error"]
    assert institutions(:colombo_bank).reload.active?
  end

  test "switch off needs a reason; switch on again" do
    hospital = institutions(:kandy_hospital) # no active staff
    post "/api/v1/admin/institutions/#{hospital.id}/deactivate", headers: @admin, params: { reason: "" }, as: :json
    assert_response :unprocessable_content

    post "/api/v1/admin/institutions/#{hospital.id}/deactivate", headers: @admin,
         params: { reason: "Test: closed" }, as: :json
    assert_response :success
    assert_not hospital.reload.active?

    post "/api/v1/admin/institutions/#{hospital.id}/activate", headers: @admin
    assert_response :success
    assert hospital.reload.active?
  end

  # ---------- Links ----------
  test "link a hospital to a bank, refuse duplicates and wrong kinds" do
    params = { hospital_id: institutions(:kandy_hospital).id, blood_bank_id: institutions(:kandy_bank).id }
    post "/api/v1/admin/hospital_bank_links", headers: @admin, params: params, as: :json
    assert_response :created
    assert_equal "link.created", last_audit.action

    post "/api/v1/admin/hospital_bank_links", headers: @admin, params: params, as: :json
    assert_response :unprocessable_content

    post "/api/v1/admin/hospital_bank_links", headers: @admin, as: :json,
         params: { hospital_id: institutions(:kandy_bank).id, blood_bank_id: institutions(:kandy_hospital).id }
    assert_response :unprocessable_content
  end

  test "cannot link to an inactive institution" do
    post "/api/v1/admin/hospital_bank_links", headers: @admin, as: :json,
         params: { hospital_id: institutions(:kandy_hospital).id, blood_bank_id: institutions(:closed_bank).id }
    assert_response :unprocessable_content
  end

  test "remove a link with a reason, then re-link the same pair" do
    link = hospital_bank_links(:colombo)
    post "/api/v1/admin/hospital_bank_links/#{link.id}/deactivate", headers: @admin, params: { reason: "" }, as: :json
    assert_response :unprocessable_content

    post "/api/v1/admin/hospital_bank_links/#{link.id}/deactivate", headers: @admin,
         params: { reason: "Test: agreement ended" }, as: :json
    assert_response :success
    assert_empty institutions(:colombo_hospital).linked_blood_banks

    assert_no_difference "HospitalBankLink.count" do # the old row is switched back on, not duplicated
      post "/api/v1/admin/hospital_bank_links", headers: @admin, as: :json,
           params: { hospital_id: link.hospital_id, blood_bank_id: link.blood_bank_id }
    end
    assert_response :created
    assert link.reload.active?
  end
end
