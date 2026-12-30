require "test_helper"

class TechnicianApiTest < ActionDispatch::IntegrationTest
  setup do
    @bank = Institution.create!(name: "Test Bank", kind: "blood_bank", active: true, bank_type: "hospital_bank")
    @other_bank = Institution.create!(name: "Other Bank", kind: "blood_bank", active: true, bank_type: "hospital_bank")
    @hospital = Institution.create!(name: "Test Hospital", kind: "hospital", active: true)
    HospitalBankLink.create!(hospital: @hospital, blood_bank: @bank)

    @technician = create_user("tech-one@test.local", "technician", @bank)
    @second_technician = create_user("tech-two@test.local", "technician", @bank)
    @other_technician = create_user("other-tech@test.local", "technician", @other_bank)
    @requester = create_user("requester@test.local", "hospital_requester", @hospital)
    @admin = create_user("admin@test.local", "admin", nil)
    @rule_set = RuleSet.active_set || RuleSet.create!(
      version: 100,
      label: "Synthetic test rules",
      settings: RuleSet::DEFAULT_SETTINGS.deep_dup,
      status: "active",
      creator: @admin
    )
    @donor = Donor.create!(
      full_name: "Synthetic Test Donor",
      date_of_birth: Date.new(1990, 1, 1),
      sex: "female",
      phone: "000-test-0001",
      district: "Test District",
      blood_group: "O+",
      status: "active"
    )
  end

  test "technician endpoints require authentication and correct bank role" do
    get "/api/v1/technician/dashboard"
    assert_response :unauthorized

    get "/api/v1/technician/dashboard", headers: auth(@requester)
    assert_response :forbidden
  end

  test "records a donation and creates a pending unit atomically" do
    assert_difference [ "Donation.count", "BloodUnit.count", "AuditEvent.count" ], 1 do
      post "/api/v1/technician/donations",
           params: donation_payload("TEST-UNIT-001"),
           headers: auth(@technician),
           as: :json
    end

    assert_response :created
    assert_equal "pending", json.dig("blood_unit", "screening_status")
    assert_equal "pending_screening", json.dig("blood_unit", "status")
  end

  test "screening passed makes a valid unit available and failed quarantines it" do
    unit = create_unit("SCREEN-001", status: "pending_screening", screening_status: "pending")

    post "/api/v1/technician/blood_units/#{unit.id}/screening",
         params: { screening: { status: "passed", source_reference: "SYNTHETIC-SCREEN-1" } },
         headers: auth(@technician),
         as: :json
    assert_response :success
    assert_equal "available", unit.reload.status

    post "/api/v1/technician/blood_units/#{unit.id}/screening",
         params: {
           screening: {
             status: "failed",
             source_reference: "SYNTHETIC-SCREEN-2",
             correction_reason: "Synthetic corrected result"
           }
         },
         headers: auth(@technician),
         as: :json
    assert_response :success
    assert_equal "quarantined", unit.reload.status
    assert_equal 2, unit.screening_events.count
  end

  test "reservation is bank scoped and updates request counters" do
    request = create_request(quantity: 1)
    unit = create_unit("RESERVE-001")
    other_unit = create_unit("OTHER-001", bank: @other_bank)

    post "/api/v1/technician/blood_requests/#{request.id}/reserve",
         params: { unit_ids: [ other_unit.id ] }, headers: auth(@technician), as: :json
    assert_response :conflict

    post "/api/v1/technician/blood_requests/#{request.id}/reserve",
         params: { unit_ids: [ unit.id ] }, headers: auth(@technician), as: :json
    assert_response :created
    assert_equal 1, request.reload.quantity_reserved
    assert_equal "reserved", request.status
    assert_equal "reserved", unit.reload.status
  end

  test "the hold time comes from the active rule set" do
    @rule_set.update_columns(settings: @rule_set.settings.merge("reservation_minutes" => 45))
    request = create_request(quantity: 1)
    unit = create_unit("HOLD-001")

    post "/api/v1/technician/blood_requests/#{request.id}/reserve",
         params: { unit_ids: [ unit.id ] }, headers: auth(@technician), as: :json
    assert_response :created
    reservation = Reservation.find_by!(blood_unit_id: unit.id)
    assert_in_delta 45.minutes, reservation.expires_at - reservation.reserved_at, 1
  end

  test "issue requires a different technician and reconciles all records" do
    request = create_request(quantity: 1)
    unit = create_unit("ISSUE-001")
    reservation = Requests::ReserveUnits.call!(actor: @technician, blood_request: request, unit_ids: [ unit.id ]).first

    post "/api/v1/technician/issues",
         params: { reservation_ids: [ reservation.id ] }, headers: auth(@technician), as: :json
    assert_response :created
    issue_id = json.fetch("blood_issues").first.fetch("id")

    post "/api/v1/technician/issues/#{issue_id}/confirm", headers: auth(@technician), as: :json
    assert_response :forbidden

    post "/api/v1/technician/issues/#{issue_id}/confirm", headers: auth(@other_technician), as: :json
    assert_response :not_found

    post "/api/v1/technician/issues/#{issue_id}/confirm", headers: auth(@second_technician), as: :json
    assert_response :success
    assert_equal "issued", unit.reload.status
    assert_equal "issued", reservation.reload.status
    assert_equal 1, request.reload.quantity_issued
    assert_equal 0, request.quantity_reserved
    assert_equal "fulfilled", request.status
  end

  test "discard requires a reason and is terminal" do
    unit = create_unit("DISCARD-001")

    post "/api/v1/technician/blood_units/#{unit.id}/discard",
         params: { reason: "" }, headers: auth(@technician), as: :json
    assert_response :unprocessable_entity

    post "/api/v1/technician/blood_units/#{unit.id}/discard",
         params: { reason: "Synthetic damaged bag" }, headers: auth(@technician), as: :json
    assert_response :success
    assert_equal "discarded", unit.reload.status

    post "/api/v1/technician/blood_units/#{unit.id}/discard",
         params: { reason: "Retry" }, headers: auth(@technician), as: :json
    assert_response :conflict
  end

  test "records only coded donor deferrals" do
    assert_difference [ "DonorDeferral.count", "AuditEvent.count" ], 1 do
      post "/api/v1/technician/deferrals",
           params: {
             donor_deferral: {
               donor_id: @donor.id,
              category_code: "temporary",
               start_date: Date.current,
               end_date: 30.days.from_now.to_date
             }
           },
           headers: auth(@technician),
           as: :json
    end
    assert_response :created

    post "/api/v1/technician/deferrals",
         params: {
           donor_deferral: {
             donor_id: @donor.id,
             category_code: "invented_clinical_policy",
             start_date: Date.current
           }
         },
         headers: auth(@technician),
         as: :json
    assert_response :unprocessable_entity
  end

  private

  def create_user(email, role, institution)
    User.create!(
      email: email,
      password: "Synthetic#2026",
      full_name: email.split("@").first,
      role: role,
      institution: institution,
      active: true
    )
  end

  def donation_payload(unit_code)
    {
      donation: {
        donor_id: @donor.id,
        collected_at: Time.current,
        weight_kg: 60,
        haemoglobin: 13.2,
        precheck_outcome: "passed",
        volume_ml: 450,
        status: "completed"
      },
      blood_unit: {
        unit_code: unit_code,
        blood_group: "O+",
        component_type: "red_cells",
        volume_ml: 450,
        expires_at: 30.days.from_now,
        storage_location: "Synthetic shelf"
      }
    }
  end

  def create_donation(bank = @bank)
    Donation.create!(
      donor: @donor,
      blood_bank: bank,
      collector: bank == @bank ? @technician : @other_technician,
      collected_at: Time.current,
      precheck_outcome: "passed",
      volume_ml: 450,
      status: "completed"
    )
  end

  def create_unit(code, bank: @bank, status: "available", screening_status: "passed")
    BloodUnit.create!(
      unit_code: code,
      donation: create_donation(bank),
      blood_bank: bank,
      blood_group: "O+",
      component_type: "red_cells",
      volume_ml: 450,
      collected_at: Time.current,
      expires_at: 30.days.from_now,
      storage_location: "Synthetic shelf",
      screening_status: screening_status,
      status: status,
      rule_set: @rule_set,
      creator: bank == @bank ? @technician : @other_technician
    )
  end

  def create_request(quantity:)
    BloodRequest.create!(
      hospital: @hospital,
      blood_bank: @bank,
      requester: @requester,
      ward: "Synthetic Ward",
      reference_code: "TEST-REQUEST-#{SecureRandom.hex(2)}",
      blood_group: "O+",
      component_type: "red_cells",
      quantity_requested: quantity,
      quantity_reserved: 0,
      quantity_issued: 0,
      urgency: "high",
      tier_entered_at: Time.current,
      needed_by: 1.day.from_now,
      status: "submitted"
    )
  end

  def auth(user)
    { "Authorization" => "Bearer #{AuthToken.issue(user)}" }
  end

  def json
    response.parsed_body
  end
end
