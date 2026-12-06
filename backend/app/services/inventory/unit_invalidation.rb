# FR-17/FR-22 and PRD §5.2 block/discard rows. Each action invalidates any active
# reservation atomically and is audited.
module Inventory
  module UnitInvalidation
    module_function

    def cancel_active_reservation!(unit, actor:, reason:)
      unit.reservations.active.lock.each do |res|
        res.update!(state: "Cancelled", released_by: actor, release_reason: reason)
        res.issues.pending.each { |i| i.update!(state: "Abandoned") }
        Audit.record!(action: "reservation.invalidated", record: res, actor: actor, reason: reason)
        Requests::SyncState.call(res.hospital_request, actor: actor, reason: "Reservation invalidated: #{reason}")
      end
    end
  end
end
