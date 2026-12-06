module Inventory
  # Quarantined → PendingScreening only; never directly to Available (PRD §5.1 rule 8).
  class Revalidate
    def self.call(unit:, actor:, reason:)
      raise Bbms::Error.new("A correction reason is required.") if reason.blank?
      ApplicationRecord.transaction do
        unit.lock!
        unit.transition_to!("PendingScreening", actor: actor, reason: reason, attrs: { state_reason: reason })
        Audit.record!(action: "unit.revalidation_requested", record: unit, actor: actor, reason: reason)
        unit
      end
    end
  end
end
