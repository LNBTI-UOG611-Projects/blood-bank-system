module TechnicianDonations
  class Create
    def self.call!(actor:, donation_attributes:, unit_attributes: nil, ip: nil)
      raise ServiceError.new("A blood bank institution is required", field: :institution) unless actor.institution&.blood_bank?

      Donation.transaction do
        donation = Donation.create!(
          donation_attributes.to_h.symbolize_keys.slice(
            :donor_id, :camp_id, :collected_at, :weight_kg, :haemoglobin,
            :precheck_outcome, :volume_ml, :status
          ).merge(
            blood_bank: actor.institution,
            assessor: actor,
            collector: actor
          )
        )

        unit = create_unit!(actor, donation, unit_attributes) if donation.precheck_outcome == "passed"
        Audit.record!(
          actor: actor,
          action: "donation.recorded",
          entity: donation,
          ip: ip,
          details: { donor_id: donation.donor_id, unit_id: unit&.id, outcome: donation.precheck_outcome }
        )
        [ donation, unit ]
      end
    end

    def self.create_unit!(actor, donation, attributes)
      raise ServiceError.new("Unit details are required after a passed pre-check", field: :blood_unit) if attributes.blank?

      values = attributes.to_h.symbolize_keys.slice(
        :unit_code, :blood_group, :component_type, :volume_ml,
        :collected_at, :expires_at, :storage_location
      )
      rule_set = RuleSet.active.first
      raise ServiceError.new("No active synthetic rule set is configured", field: :rule_set) unless rule_set

      BloodUnit.create!(
        values.merge(
          donation: donation,
          blood_bank: actor.institution,
          collected_at: values[:collected_at].presence || donation.collected_at,
          volume_ml: values[:volume_ml].presence || donation.volume_ml,
          screening_status: "pending",
          status: "pending_screening",
          rule_set: rule_set,
          creator: actor
        )
      )
    end

    private_class_method :create_unit!
  end
end
