module SponsorAccounts
  class Register
    USER_ATTRIBUTES = %i[email password password_confirmation full_name].freeze
    PROFILE_ATTRIBUTES = %i[sponsor_type organisation_name contact_person phone].freeze

    def self.call!(attributes:, ip: nil)
      values = attributes.to_h.symbolize_keys

      User.transaction do
        user = User.create!(
          values.slice(*USER_ATTRIBUTES).merge(role: "sponsor", active: true)
        )
        sponsor = Sponsor.create!(
          values.slice(*PROFILE_ATTRIBUTES).merge(user: user, active: true)
        )
        Audit.record!(
          actor: user,
          action: "sponsor.registered",
          entity: sponsor,
          ip: ip,
          details: { sponsor_type: sponsor.sponsor_type }
        )
        sponsor
      end
    end
  end
end
