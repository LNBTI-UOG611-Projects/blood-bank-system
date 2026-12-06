# FR-15/FR-16: register a unit linked to its donation. Expiry comes only from the
# named active rule set; missing rules fail closed (unit stays unavailable).
module Inventory
  class RegisterUnit
    def self.call(...) = new(...).call

    def initialize(donation:, actor:, attrs:)
      @donation = donation
      @actor = actor
      @attrs = attrs
    end

    def call
      ApplicationRecord.transaction do
        rules = RuleSet.active
        shelf = rules&.shelf_life_days(@attrs[:component].to_s)
        unit = BloodUnit.new(
          @attrs.merge(
            donation: @donation,
            blood_bank_id: @donation.blood_bank_id,
            collected_at: @donation.collected_at,
            screening_event: @donation.latest_screening,
            rule_set: shelf ? rules : nil,
            expires_at: shelf ? @donation.collected_at + shelf.days : nil,
            state: "PendingScreening",
            created_by: @actor
          )
        )
        unit.save!
        Audit.record!(action: "unit.registered", record: unit, actor: @actor,
                      changes: unit.slice(:unit_code, :blood_group, :component, :volume_ml, :expires_at))
        Inventory::ApplyScreening.call(unit: unit, actor: @actor) if unit.screening_event
        unit
      end
    end
  end
end
