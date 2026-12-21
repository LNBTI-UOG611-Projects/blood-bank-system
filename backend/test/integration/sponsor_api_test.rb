require "test_helper"

class SponsorApiTest < ActionDispatch::IntegrationTest
  setup do
    @bank = Institution.create!(name: "Synthetic Sponsor Test Bank", kind: "blood_bank")
    @manager = create_user("camp.manager@example.test", "camp_manager", @bank)
    @officer = create_user("medical.officer@example.test", "medical_officer", @bank)
    @sponsor_user = create_user("sponsor.one@example.test", "sponsor")
    @other_sponsor_user = create_user("sponsor.two@example.test", "sponsor")
    @sponsor = create_sponsor(@sponsor_user, "Synthetic Sponsor One")
    @other_sponsor = create_sponsor(@other_sponsor_user, "Synthetic Sponsor Two")
    @published_camp = create_camp("Published Sponsor Camp", "published")
    @draft_camp = create_camp("Draft Internal Camp", "draft")
  end

  test "self registration creates a sponsor account and audited profile" do
    payload = {
      sponsor: {
        email: "new.sponsor@example.test",
        password: "Password123!",
        password_confirmation: "Password123!",
        full_name: "Synthetic New Sponsor Account",
        sponsor_type: "organisation",
        organisation_name: "Synthetic Community Partner",
        contact_person: "Synthetic Contact",
        phone: "0000001000"
      }
    }

    assert_difference [ "User.count", "Sponsor.count", "AuditEvent.count" ], 1 do
      post "/api/v1/auth/register/sponsor", params: payload, as: :json
      assert_response :created
    end

    body = response.parsed_body
    assert body.fetch("token").present?
    assert_equal "sponsor", body.dig("user", "role")
    assert_nil body.dig("user", "institution")
    assert_equal "Synthetic Community Partner", body.dig("sponsor", "display_name")
  end

  test "registration rejects organisation profiles without an organisation name" do
    post "/api/v1/auth/register/sponsor",
         params: {
           sponsor: {
             email: "invalid.sponsor@example.test",
             password: "Password123!",
             password_confirmation: "Password123!",
             full_name: "Synthetic Invalid Sponsor",
             sponsor_type: "organisation",
             contact_person: "Synthetic Contact",
             phone: "0000001001"
           }
         },
         as: :json

    assert_response :unprocessable_entity
    assert response.parsed_body.dig("errors", "organisation_name").present?
  end

  test "published camp catalogue excludes draft camps and internal fields" do
    get "/api/v1/sponsor/camps", headers: auth_headers(@sponsor_user)
    assert_response :success

    camps = response.parsed_body.fetch("camps")
    assert_equal [ @published_camp.id ], camps.map { |camp| camp.fetch("id") }
    assert_not_includes response.body, @draft_camp.name
    assert_not_includes response.body, "rejection_reason"
    assert_not_includes response.body, "managed_by"
  end

  test "sponsor creates a non-payment offer for a published camp" do
    payload = {
      offer: {
        camp_id: @published_camp.id,
        support_type: "refreshments",
        description: "Synthetic refreshments for volunteers",
        quantity_detail: "120 sealed drink packs",
        delivery_date: 3.days.from_now.to_date,
        amount: 50_000,
        status: "accepted"
      }
    }

    assert_difference [ "CampSponsorship.count", "AuditEvent.count" ], 1 do
      post "/api/v1/sponsor/offers",
           params: payload,
           headers: auth_headers(@sponsor_user),
           as: :json
      assert_response :created
    end

    offer = CampSponsorship.order(:id).last
    assert_equal "proposed", offer.status
    assert_equal "120 sealed drink packs", offer.quantity_detail
    assert_not_includes offer.attributes, "amount"
    assert_not_includes response.body, "50000"
  end

  test "sponsor cannot offer support for a non-published camp" do
    assert_no_difference "CampSponsorship.count" do
      post "/api/v1/sponsor/offers",
           params: {
             offer: {
               camp_id: @draft_camp.id,
               support_type: "venue",
               description: "Synthetic venue support"
             }
           },
           headers: auth_headers(@sponsor_user),
           as: :json
      assert_response :not_found
    end
  end

  test "offer list and direct lookup are limited to the current sponsor" do
    own_offer = create_offer(@sponsor)
    other_offer = create_offer(@other_sponsor, support_type: "publicity")

    get "/api/v1/sponsor/offers", headers: auth_headers(@sponsor_user)
    assert_response :success
    ids = response.parsed_body.fetch("offers").map { |offer| offer.fetch("id") }
    assert_includes ids, own_offer.id
    assert_not_includes ids, other_offer.id

    get "/api/v1/sponsor/offers/#{other_offer.id}", headers: auth_headers(@sponsor_user)
    assert_response :not_found
  end

  test "sponsor can edit and withdraw only a proposed offer" do
    offer = create_offer(@sponsor)

    assert_difference "AuditEvent.count", 1 do
      patch "/api/v1/sponsor/offers/#{offer.id}",
            params: { offer: { quantity_detail: "160 sealed drink packs" } },
            headers: auth_headers(@sponsor_user),
            as: :json
      assert_response :success
    end
    assert_equal "160 sealed drink packs", offer.reload.quantity_detail

    assert_difference "AuditEvent.count", 1 do
      post "/api/v1/sponsor/offers/#{offer.id}/withdraw",
           params: { reason: "Synthetic supply unavailable" },
           headers: auth_headers(@sponsor_user),
           as: :json
      assert_response :success
    end
    assert_equal "withdrawn", offer.reload.status

    patch "/api/v1/sponsor/offers/#{offer.id}",
          params: { offer: { description: "Disallowed terminal edit" } },
          headers: auth_headers(@sponsor_user),
          as: :json
    assert_response :conflict
  end

  test "accepted offers cannot be edited or withdrawn by the sponsor" do
    offer = create_offer(@sponsor)
    offer.update!(status: "accepted", decider: @manager, decided_at: Time.current)

    patch "/api/v1/sponsor/offers/#{offer.id}",
          params: { offer: { description: "Disallowed accepted edit" } },
          headers: auth_headers(@sponsor_user),
          as: :json
    assert_response :conflict

    post "/api/v1/sponsor/offers/#{offer.id}/withdraw",
         headers: auth_headers(@sponsor_user),
         as: :json
    assert_response :conflict
  end

  test "profile endpoint returns and updates only the signed-in sponsor" do
    get "/api/v1/sponsor/profile", headers: auth_headers(@sponsor_user)
    assert_response :success
    assert_equal @sponsor.id, response.parsed_body.dig("sponsor", "id")

    assert_difference "AuditEvent.count", 1 do
      patch "/api/v1/sponsor/profile",
            params: {
              sponsor: {
                organisation_name: "Synthetic Sponsor One Updated",
                contact_person: "Synthetic Updated Contact",
                phone: "0000002000"
              }
            },
            headers: auth_headers(@sponsor_user),
            as: :json
      assert_response :success
    end
    assert_equal "Synthetic Sponsor One Updated", @sponsor.reload.organisation_name
    assert_equal "Synthetic Sponsor Two", @other_sponsor.reload.organisation_name
  end

  test "dashboard derives only current sponsor totals" do
    own_offer = create_offer(@sponsor)
    own_offer.update!(status: "accepted", decider: @manager, decided_at: Time.current)
    create_offer(@other_sponsor, support_type: "publicity")

    get "/api/v1/sponsor/dashboard", headers: auth_headers(@sponsor_user)
    assert_response :success
    assert_equal 1, response.parsed_body.dig("summary", "supported_camps")
    assert_equal 0, response.parsed_body.dig("summary", "proposed_offers")
    assert_equal [ own_offer.id ], response.parsed_body.fetch("upcoming_offers").map { |row| row.fetch("id") }
  end

  test "non-sponsor roles cannot access sponsor endpoints" do
    get "/api/v1/sponsor/camps", headers: auth_headers(@manager)
    assert_response :forbidden
  end

  private

  def create_user(email, role, institution = nil)
    User.create!(
      email: email,
      full_name: "Synthetic #{role.tr('_', ' ')}",
      role: role,
      institution: institution,
      password: "Password123!"
    )
  end

  def create_sponsor(user, organisation_name)
    Sponsor.create!(
      user: user,
      sponsor_type: "organisation",
      organisation_name: organisation_name,
      contact_person: "Synthetic Contact",
      phone: "0000000000"
    )
  end

  def create_camp(name, status)
    BloodCamp.create!(
      blood_bank: @bank,
      manager: @manager,
      approver: status == "published" ? @officer : nil,
      approved_at: status == "published" ? Time.current : nil,
      name: name,
      organiser_name: "Synthetic Organiser",
      organiser_phone: "0000000001",
      starts_at: 2.days.from_now,
      ends_at: 2.days.from_now + 6.hours,
      venue: "Synthetic Community Hall",
      district: "Colombo",
      expected_donors: 100,
      capacity: 120,
      status: status
    )
  end

  def create_offer(sponsor, support_type: "refreshments")
    CampSponsorship.create!(
      camp: @published_camp,
      sponsor: sponsor,
      support_type: support_type,
      description: "Synthetic #{support_type} support",
      quantity_detail: "100 synthetic units",
      delivery_date: 1.day.from_now.to_date
    )
  end

  def auth_headers(user)
    { "Authorization" => "Bearer #{AuthToken.issue(user)}" }
  end
end
