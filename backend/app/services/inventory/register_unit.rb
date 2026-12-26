module Inventory
  class RegisterUnit
    def self.call!(actor:, attributes:, ip: nil)
      values = attributes.to_h.symbolize_keys.slice(
        :unit_code, :donation_id, :blood_group, :component_type, :volume_ml,
        :collected_at, :expires_at, :storage_location
      )
      donation = Donation.for_bank(actor.institution_id).find(values.delete(:donation_id))
      rule_set = RuleSet.active.first
      raise ServiceError.new("No active synthetic rule set is configured", field: :rule_set) unless rule_set

      BloodUnit.transaction do
        unit = BloodUnit.create!(
          values.merge(
            donation: donation,
            blood_bank: actor.institution,
            screening_status: "pending",
            status: "pending_screening",
            rule_set: rule_set,
            creator: actor
          )
        )
        Audit.record!(actor: actor, action: "blood_unit.registered", entity: unit, ip: ip, details: { donation_id: donation.id })
        unit
      end
    end
  end
end
