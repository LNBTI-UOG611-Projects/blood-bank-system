# FR-21/FR-31/FR-33: release or cancel an unissued reservation. The unit returns
# to Available only if it is still valid; otherwise it stays blocked.
module Requests
  class ReleaseReservation
    def self.release!(reservation:, actor:, reason:, state: "Cancelled", sync: true)
      raise Bbms::Error.new("A reason is required.") if reason.blank?

      ApplicationRecord.transaction do
        reservation.lock!
        raise Bbms::Conflict.new("Reservation is already #{reservation.state}.") unless reservation.state == "Active"

        unit = reservation.blood_unit.lock!
        reservation.update!(state: state, released_by: actor, release_reason: reason)
        reservation.issues.pending.each { |i| i.update!(state: "Abandoned") }

        if unit.state == "Reserved"
          if unit.expired?
            unit.transition_to!("Expired", actor: actor, reason: "Expired while reserved")
          elsif unit.screening_event&.status == "Passed"
            unit.transition_to!("Available", actor: actor, reason: "Reservation #{state.downcase}")
          else
            unit.transition_to!("Quarantined", actor: actor, reason: "Screening no longer Passed")
          end
        end

        Audit.record!(action: "reservation.#{state.downcase}", record: reservation, actor: actor, reason: reason)
        SyncState.call(reservation.hospital_request, actor: actor, reason: reason) if sync
        reservation
      end
    end
  end
end
