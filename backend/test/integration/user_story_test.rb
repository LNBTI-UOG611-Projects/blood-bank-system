require "test_helper"
require_relative "../support/medical_officer_test_data"

# The demonstration user story, played through the real API by all eight roles, then undone.
# It runs once for each data set of the user story document. The story accounts are the SAME every time,
# which only works because StoryRun.undo! puts the database back exactly as it was.
class UserStoryTest < ActionDispatch::IntegrationTest
  include MedicalOfficerTestData

  DATA_SETS = [
    { component: "red_cells", ward: "Ward 7", ref: "STORY-R1", camp: "Story Camp - Town Hall", venue: "Colombo Town Hall",
      in_days: 7, support: "refreshments", quantity: "120 drink packs", unit: "STORY-U1", volume: 280,
      weight: "62.5", haemoglobin: "14.2", expiry_days: 42, attended: 45 },
    { component: "whole_blood", ward: "Surgery 2", ref: "STORY-R2", camp: "Story Camp - Library", venue: "Borella Public Library",
      in_days: 10, support: "publicity", quantity: "200 posters", unit: "STORY-U2", volume: 450,
      weight: "63.0", haemoglobin: "13.8", expiry_days: 35, attended: 38 },
    { component: "platelets", ward: "ICU", ref: "STORY-R3", camp: "Story Camp - School Hall", venue: "Dehiwala School Hall",
      in_days: 14, support: "transport", quantity: "1 van for the day", unit: "STORY-U3", volume: 60,
      weight: "64.1", haemoglobin: "14.5", expiry_days: 5, attended: 52 }
  ].freeze

  setup do
    officer      # these two accounts are part of "before the story"
    camp_manager
  end

  test "the whole story works with every data set, and undo puts every table back" do
    DATA_SETS.each do |data|
      clear_rate_limits
      before = picture
      StoryRun.start!
      play(data)
      assert_equal 3, StoryRun.differences["users"][:added], "donor, sponsor and second technician"

      StoryRun.undo!
      assert_equal before, picture, "#{data[:ref]}: every table is exactly as before the story"
      refute StoryRun.started?

      api :post, "/auth/login", params: { email: "story.donor@bbms.test", password: PASSWORD }, status: :unauthorized
    end
  end

  test "a second start is refused and undo needs a start" do
    assert_raises(StoryRun::Error) { StoryRun.undo! }
    StoryRun.start!
    assert_raises(StoryRun::Error) { StoryRun.start! }
    assert_empty StoryRun.differences
  end

  private

  def play(data)
    manager  = users(:bank_manager)
    group    = "AB-"

    # 1. Admin creates the second technician, and corrects the name
    api :post, "/admin/users", as: users(:admin), status: :created, params: {
      user: { email: "story.technician@bbms.test", full_name: "Story Tech", role: "technician", institution_id: institutions(:colombo_bank).id }
    }
    api :post, "/auth/login", params: { email: "story.technician@bbms.test", password: json["temporary_password"] }, status: :created
    second_technician = json["token"]
    technician_id = json.dig("user", "id")
    api :patch, "/admin/users/#{technician_id}", as: users(:admin), params: { user: { full_name: "Story Technician" } }

    # 2. Hospital requester: the shelf is empty, so ask for one unit
    api :get, "/hospital_requester/stock?component_type=#{data[:component]}", as: users(:requester)
    assert_equal 0, json["counts"].find { |c| c["blood_group"] == group }["available_units"]
    api :post, "/hospital_requester/requests", as: users(:requester), status: :created, params: {
      blood_request: { blood_bank_id: institutions(:colombo_bank).id, ward: data[:ward], reference_code: data[:ref], blood_group: group,
                       component_type: data[:component], quantity_requested: 1, urgency: "standard", needed_by: 1.day.from_now.iso8601 }
    }
    request_id = json.dig("blood_request", "id")
    # … the same request was sent twice by mistake, so the second one is cancelled
    api :post, "/hospital_requester/requests", as: users(:requester), status: :created, params: {
      blood_request: { blood_bank_id: institutions(:colombo_bank).id, ward: data[:ward], reference_code: "#{data[:ref]}B", blood_group: group,
                       component_type: data[:component], quantity_requested: 1, urgency: "standard", needed_by: 1.day.from_now.iso8601 }
    }
    api :post, "/hospital_requester/requests/#{json.dig('blood_request', 'id')}/cancel", as: users(:requester), params: { reason: "Sent twice by mistake" }
    assert_equal "cancelled", json.dig("blood_request", "status")

    # 3. Blood bank manager moves it to High
    api :post, "/bank_manager/blood_requests/#{request_id}/change_priority", as: manager,
        params: { urgency: "high", reason: "The ward phoned: surgery is tomorrow" }

    # 4. Camp manager plans a camp, 5. Medical officer approves it
    starts = (Time.zone.now + data[:in_days].days).change(hour: 9)
    api :post, "/camp_manager/camps", as: camp_manager, status: :created, params: {
      camp: { name: data[:camp], venue: data[:venue], district: "Colombo", starts_at: starts.iso8601, ends_at: (starts + 6.hours).iso8601, expected_donors: 50 }
    }
    camp_id = json.dig("camp", "id")
    api :post, "/camp_manager/camps/#{camp_id}/submit", as: camp_manager
    api :post, "/medical_officer/camps/#{camp_id}/approve", as: officer, params: { note: "Approved for the story" }

    # 6. Sponsor registers (dashboard opens at once) and offers support, 7. Camp manager accepts
    api :post, "/auth/register/sponsor", status: :created, params: {
      sponsor: { email: "story.sponsor@bbms.test", password: PASSWORD, password_confirmation: PASSWORD, full_name: "Story Sponsor",
                 contact_person: "Story Sponsor", sponsor_type: "organisation", organisation_name: "Story Foods (Synthetic)", phone: "0112000026" }
    }
    sponsor = json["token"]
    api :get, "/sponsor/dashboard", as: sponsor
    api :post, "/sponsor/offers", as: sponsor, status: :created, params: {
      offer: { camp_id: camp_id, support_type: data[:support], description: "Support for the story camp", quantity_detail: "To be confirmed" }
    }
    offer_id = json.dig("offer", "id")
    api :patch, "/sponsor/offers/#{offer_id}", as: sponsor, params: { offer: { quantity_detail: data[:quantity] } }
    assert_equal data[:quantity], json.dig("offer", "quantity_detail")
    api :post, "/sponsor/offers", as: sponsor, status: :created, params: {
      offer: { camp_id: camp_id, support_type: "other", description: "Chairs for the waiting area", quantity_detail: "10 chairs" }
    }
    api :post, "/sponsor/offers/#{json.dig('offer', 'id')}/withdraw", as: sponsor, params: { reason: "The chairs are not available" }
    assert_equal "withdrawn", json.dig("offer", "status")
    api :post, "/camp_manager/sponsorships/#{offer_id}/decide", as: camp_manager, params: { decision: "accepted" }
    api :get, "/sponsor/offers/#{offer_id}", as: sponsor
    assert_equal %w[proposed proposed accepted], json.dig("offer", "status_history").map { |h| h["status"] }

    # 8. Donor registers, completes the profile and books the camp
    donor = register_donor(:created)
    register_donor(:unprocessable_content) # the same email cannot register twice
    api :post, "/donor/appointments", as: donor, params: { camp_id: camp_id }, status: :unprocessable_content # no profile yet
    api :post, "/donor/profile", as: donor, status: :created, params: {
      profile: { full_name: "Story Donor", date_of_birth: "1995-05-20", sex: "male", blood_group: group, phone: "0770002026", district: "Colombo" },
      sms_consent: true
    }
    api :post, "/donor/appointments", as: donor, params: { camp_id: camp_id }, status: :created
    # … cancelled by mistake, so the donor books again
    api :post, "/donor/appointments/#{json.dig('appointment', 'id')}/cancel", as: donor
    api :post, "/donor/appointments", as: donor, params: { camp_id: camp_id }, status: :created

    # 9. Camp manager sends the camp notice, 10. Medical officer sends an urgent call-up; the donor answers both
    api :post, "/camp_manager/sms_notices", as: camp_manager, status: :created,
        params: { camp_id: camp_id, message: "Thank you for booking. See you at the camp." }
    api :get, "/medical_officer/candidates?blood_group=#{group}", as: officer
    donor_id = json["candidates"].find { |c| c["full_name"] == "Story Donor" }["id"]
    api :post, "/medical_officer/campaigns", as: officer, status: :created,
        params: { blood_group: group, donor_ids: [donor_id], message: "AB- blood is needed. Can you donate this week?" }
    campaign_id = json.dig("campaign", "id")
    api :post, "/medical_officer/campaigns/#{campaign_id}/deliver", as: officer
    api :get, "/donor/sms_messages", as: donor
    assert_equal 2, json["messages"].size
    json["messages"].each { |m| api :post, "/donor/sms_messages/#{m['id']}/respond", as: donor, params: { response: "accepted" } }
    api :get, "/medical_officer/campaigns/#{campaign_id}", as: officer
    assert_equal 1, json.dig("campaign", "counts", "accepted")

    # 11. Technician records the donation at the camp and the screening result
    api :get, "/technician/donors?query=Story", as: users(:technician)
    booking = json["donors"].first["camp_bookings"].first
    assert_equal data[:camp], booking["camp_name"]
    api :post, "/technician/donations", as: users(:technician), status: :created, params: {
      donation: { donor_id: donor_id, appointment_id: booking["id"], collected_at: Time.current.iso8601, weight_kg: data[:weight],
                  haemoglobin: data[:haemoglobin], precheck_outcome: "passed", volume_ml: data[:volume], status: "completed" },
      blood_unit: { unit_code: data[:unit], blood_group: group, component_type: data[:component], volume_ml: data[:volume],
                    collected_at: Time.current.iso8601, expires_at: data[:expiry_days].days.from_now.iso8601, storage_location: "Fridge 1, shelf A" }
    }
    unit_id = json.dig("blood_unit", "id")
    donation_id = json.dig("donation", "id")
    assert_equal "pending_screening", json.dig("blood_unit", "status")
    api :post, "/technician/blood_units/#{unit_id}/screening", as: users(:technician),
        params: { screening: { status: "passed", source_reference: "STORY-SCREEN" } }
    assert_equal "available", json.dig("blood_unit", "status")

    # … a second bag from the same donation is damaged, so it is discarded
    api :post, "/technician/blood_units", as: users(:technician), status: :created, params: {
      blood_unit: { donation_id: donation_id, unit_code: "STORY-X1", blood_group: group, component_type: "plasma", volume_ml: 200,
                    collected_at: Time.current.iso8601, expires_at: 30.days.from_now.iso8601, storage_location: "Freezer 1" }
    }
    api :post, "/technician/blood_units/#{json.dig('blood_unit', 'id')}/discard", as: users(:technician), params: { reason: "Bag seal damaged" }
    assert_equal "discarded", json.dig("blood_unit", "status")

    # 12. The donor and the camp manager see it
    api :get, "/donor/donations", as: donor
    assert_equal [1, data[:camp]], [json.dig("summary", "total"), json["donations"].first["place"]]
    api :get, "/camp_manager/registrations?camp_id=#{camp_id}", as: camp_manager
    assert_equal %w[attended cancelled], json["registrations"].map { |r| r["status"] }.sort

    # 13. Technician reserves the unit and starts the issue; only a DIFFERENT technician may confirm it
    api :get, "/technician/blood_requests/#{request_id}", as: users(:technician)
    assert_equal [data[:unit]], json["candidate_units"].map { |u| u["unit_code"] }
    api :post, "/technician/blood_requests/#{request_id}/reserve", as: users(:technician), params: { unit_ids: [unit_id] }, status: :created
    # … the manager releases it once to check the label, so it is reserved again
    api :get, "/bank_manager/reservations", as: manager
    api :post, "/bank_manager/reservations/#{json['reservations'].first['id']}/release", as: manager, params: { reason: "Label must be checked again" }
    api :post, "/technician/blood_requests/#{request_id}/reserve", as: users(:technician), params: { unit_ids: [unit_id] }, status: :created
    reservation_id = json["reservations"].first["id"]
    api :post, "/technician/issues", as: users(:technician), params: { reservation_ids: [reservation_id] }, status: :created
    issue_id = json["blood_issues"].first["id"]
    api :post, "/technician/issues/#{issue_id}/confirm", as: users(:technician), status: :forbidden
    api :post, "/technician/issues/#{issue_id}/confirm", as: second_technician

    # 14. The hospital has its unit
    api :get, "/hospital_requester/requests/#{request_id}", as: users(:requester)
    assert_equal ["fulfilled", 1], json["blood_request"].values_at("status", "quantity_issued")

    # 15. Camp manager closes the camp
    api :patch, "/camp_manager/outcomes/#{camp_id}", as: camp_manager, params: { attended_count: data[:attended] }
    assert_equal ["completed", data[:attended], 1], json["camp"].values_at("status", "attended_count", "collected")

    # 16. Admin finds the story in the audit log and disables the temporary technician account
    api :get, "/admin/audit_events", as: users(:admin)
    api :post, "/admin/users/#{technician_id}/disable", as: users(:admin), params: { reason: "Temporary account for the camp" }
    actions = AuditEvent.pluck(:action)
    %w[user.created user.disabled blood_request.cancelled sponsorship.withdrawn appointment.cancelled blood_unit.discarded reservation.released blood_request.created camp.approved sponsor.registered sponsorship.accepted appointment.registered
       donation.recorded blood_issue.confirmed camp.completed].each { |action| assert_includes actions, action }
  end

  def register_donor(status)
    api :post, "/auth/register", status: status, params: {
      user: { full_name: "Story Donor", email: "story.donor@bbms.test", password: PASSWORD, password_confirmation: PASSWORD, role: "donor" }
    }
    json["token"]
  end

  # as: a User, or the token from a login / sign-up answer
  def api(verb, path, as: nil, params: nil, status: :success)
    headers = as.is_a?(String) ? { "Authorization" => "Bearer #{as}" } : (as ? auth(as) : {})
    public_send(verb, "/api/v1#{path}", params: params, headers: headers, as: :json)
    assert_response status, "#{verb.upcase} #{path} answered #{response.status}: #{response.body.first(300)}"
  end

  def clear_rate_limits
    Api::V1::SessionsController::LOGIN_LIMIT_STORE.clear
    Api::V1::RegistrationsController::REGISTER_LIMIT_STORE.clear
  end

  # Every row of every table, as text
  def picture
    db = ActiveRecord::Base.lease_connection
    StoryRun.tables.to_h { |t| [t, db.select_values("SELECT to_jsonb(x)::text FROM public.#{db.quote_table_name(t)} x ORDER BY id")] }
  end
end
