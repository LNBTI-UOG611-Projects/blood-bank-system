module Inventory
  class Discard
    def self.call(unit:, actor:, reason:)
      raise Bbms::Error.new("A discard reason is required.") if reason.blank?
      ApplicationRecord.transaction do
        unit.lock!
        UnitInvalidation.cancel_active_reservation!(unit, actor: actor, reason: "Unit discarded")
        unit.transition_to!("Discarded", actor: actor, reason: reason, attrs: { state_reason: reason })
        Audit.record!(action: "unit.discarded", record: unit, actor: actor, reason: reason)
        unit
      end
    end
  end
end
