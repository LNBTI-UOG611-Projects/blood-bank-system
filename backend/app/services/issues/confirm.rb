# FR-32/FR-34: a second, distinct technician rechecks every hard block and
# confirms. Unit → Issued (terminal), reservation → Issued, request quantities
# reconcile — all in one transaction with the audit event.
module Issues
  class Confirm
    def self.call(issue:, actor:)
      raise Bbms::Forbidden.new("Only Blood Bank Technicians can confirm an issue.") unless actor.technician?
      raise Bbms::SelfConfirmation if issue.initiated_by_id == actor.id

      ApplicationRecord.transaction do
        issue.lock!
        raise Bbms::Conflict.new("Issue is #{issue.state}.") unless issue.state == "PendingConfirmation"

        reservation = issue.reservation.lock!
        Checks.assert_issuable!(reservation, actor)

        unit = reservation.blood_unit
        request = reservation.hospital_request.lock!
        now = Time.current

        unit.transition_to!("Issued", actor: actor, reason: "Issue ##{issue.id} confirmed (prototype)")
        reservation.update!(state: "Issued")
        request.update!(quantity_issued: request.quantity_issued + 1)
        issue.update!(state: "Confirmed", confirmed_by: actor, confirmed_at: now)

        Audit.record!(action: "issue.confirmed", record: issue, actor: actor,
                      changes: { initiated_by: issue.initiated_by_id, confirmed_by: actor.id,
                                 unit_id: unit.id, request_id: request.id })
        Requests::SyncState.call(request, actor: actor, reason: "Unit issued")
        issue
      end
    end
  end
end
