module Inventory
  # Scheduled sweep (bin/rails bbms:sweep): marks expired units and lapsed reservations.
  # The availability predicate already excludes them, so the sweep only records state.
  class ExpirySweep
    def self.call(at: Time.current)
      expired = 0
      BloodUnit.where(state: %w[PendingScreening Available Reserved Quarantined InTransit])
               .where("expires_at <= ?", at).find_each do |unit|
        ApplicationRecord.transaction do
          unit.lock!
          UnitInvalidation.cancel_active_reservation!(unit, actor: nil, reason: "Unit expired")
          unit.transition_to!("Expired", actor: nil, reason: "Expiry reached")
          Audit.record!(action: "unit.expired", record: unit, actor: nil)
          expired += 1
        end
      end
      lapsed = Requests::ExpireReservations.call(at: at)
      { units_expired: expired, reservations_expired: lapsed }
    end
  end
end
