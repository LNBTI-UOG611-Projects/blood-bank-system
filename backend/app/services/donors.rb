# FR-05, FR-37: what a Donor can do with their own donor record.
# Same pattern as Camps: change + audit row in ONE transaction (AD-7, AC-20).
module Donors
  PROFILE_FIELDS = %i[full_name date_of_birth sex blood_group phone district].freeze

  # The donor's own record (nil until the profile is completed).
  def self.for_user(user)
    Donor.find_by(user_id: user.id)
  end

  # "Complete your donor profile": creates the donors row linked to this login.
  def self.complete_profile!(actor:, attrs:, sms_consent: false, ip: nil)
    raise ServiceError.new("You already completed your donor profile") if for_user(actor)

    donor = Donor.new(attrs.to_h.symbolize_keys.slice(*PROFILE_FIELDS))
    donor.user_id = actor.id
    donor.status = "active"
    if sms_consent
      donor.sms_consent = true
      donor.consent_source = "self_registration"
      donor.consent_at = Time.current
    end

    Donor.transaction do
      donor.save!
      Audit.record!(actor: actor, action: "donor.profile_completed", entity: donor, ip: ip,
                    details: { sms_consent: donor.sms_consent })
    end

    donor
  end

  # Update the donor's own details (not consent, that has its own action).
  def self.update_profile!(actor:, donor:, attrs:, ip: nil)
    Donor.transaction do
      donor.update!(attrs.to_h.symbolize_keys.slice(*PROFILE_FIELDS))
      changed = donor.saved_changes.keys & PROFILE_FIELDS.map(&:to_s)
      # Field names only: no personal values in the audit log
      Audit.record!(actor: actor, action: "donor.profile_updated", entity: donor, ip: ip,
                    details: { fields: changed }) if changed.any?
    end

    donor
  end

  # FR-05, FR-37: turn SMS consent on or off.
  def self.update_sms_preferences!(actor:, donor:, sms_consent:, ip: nil)
    Donor.transaction do
      if sms_consent
        donor.update!(sms_consent: true, consent_source: "self_registration", consent_at: Time.current,
                      do_not_contact: false, opted_out_at: nil)
      else
        donor.update!(sms_consent: false, do_not_contact: true, opted_out_at: Time.current)
      end
      Audit.record!(actor: actor, action: "donor.sms_preferences_changed", entity: donor, ip: ip,
                    details: { sms_consent: donor.sms_consent })
    end

    donor
  end
end