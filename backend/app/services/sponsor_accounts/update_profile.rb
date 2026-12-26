module SponsorAccounts
  class UpdateProfile
    PROFILE_ATTRIBUTES = %i[sponsor_type organisation_name contact_person phone].freeze
    USER_ATTRIBUTES = %i[email full_name].freeze

    def self.call!(actor:, attributes:, ip: nil)
      sponsor = Sponsor.find_by(user_id: actor.id)
      raise ServiceError.new("Sponsor profile is unavailable", field: :profile, status: :not_found) unless sponsor

      values = attributes.to_h.symbolize_keys

      Sponsor.transaction do
        actor.update!(values.slice(*USER_ATTRIBUTES))
        sponsor.update!(values.slice(*PROFILE_ATTRIBUTES))
        Audit.record!(
          actor: actor,
          action: "sponsor.profile_updated",
          entity: sponsor,
          ip: ip,
          details: { sponsor_type: sponsor.sponsor_type }
        )
        sponsor
      end
    end
  end
end
