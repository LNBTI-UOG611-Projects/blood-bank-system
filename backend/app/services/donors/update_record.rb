module Donors
  # FR-07 / FR-37: the Medical Officer In-Charge corrects a donor's master data and contact flags.
  # Own file (Donors::UpdateRecord) so Nayanajith's app/services/donors.rb never conflicts.
  #
  #   Donors::UpdateRecord.call!(actor: officer, donor: donor, attrs: { phone: "0771234567" })
  #   Donors::UpdateRecord.call!(actor: officer, donor: donor, attrs: { do_not_contact: true }, reason: "Donor phoned to opt out")
  #
  # Not editable here: SMS consent (only the donor gives or withdraws it), blood group (comes from
  # the laboratory process), and anything medical. Status and contact flags need a reason.
  module UpdateRecord
    module_function

    FIELDS = %i[full_name phone district status do_not_contact callup_suppressed].freeze
    NEED_REASON = %w[status do_not_contact callup_suppressed].freeze

    def call!(actor:, donor:, attrs:, reason: nil, ip: nil)
      raise ServiceError.new("Only a medical officer can change donor records", field: :base) unless actor.role == "medical_officer"

      Donor.transaction do
        donor.lock!
        donor.assign_attributes(attrs.to_h.symbolize_keys.slice(*FIELDS))
        changed = donor.changed
        raise ServiceError.new("Nothing changed", field: :base) if changed.empty?
        if (changed & NEED_REASON).any? && reason.to_s.strip.length < 5
          raise ServiceError.new("Give a reason (at least 5 characters) for changing the status or contact flags", field: :reason)
        end

        # An opt-out is kept with its time (FR-37); turning it off again clears the time
        donor.opted_out_at = donor.do_not_contact ? (donor.opted_out_at || Time.current) : nil if donor.do_not_contact_changed?
        donor.save!

        # Field NAMES only, never the values: the audit log must not copy contact data (PRD §7)
        Audit.record!(actor: actor, action: "donor.updated", entity: donor, ip: ip, reason: reason.to_s.strip.presence,
                      details: { fields: changed - %w[updated_at opted_out_at] })
      end
      donor
    end
  end
end
