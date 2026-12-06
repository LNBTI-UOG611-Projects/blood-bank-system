module Inventory
  class Quarantine
    def self.call(unit:, actor:, reason:)
      raise Bbms::Error.new("A reason is required.") if reason.blank?
      ApplicationRecord.transaction do
        unit.lock!
        UnitInvalidation.cancel_active_reservation!(unit, actor: actor, reason: reason)
        unit.transition_to!("Quarantined", actor: actor, reason: reason, attrs: { state_reason: reason })
        Audit.record!(action: "unit.quarantined", record: unit, actor: actor, reason: reason)
        unit
      end
    end
  end
end
