# FR-32: first technician initiates an issue against a current reservation.
module Issues
  class Initiate
    def self.call(reservation:, actor:)
      raise Bbms::Forbidden.new("Only Blood Bank Technicians can initiate an issue.") unless actor.technician?

      ApplicationRecord.transaction do
        reservation.lock!
        Checks.assert_issuable!(reservation, actor)
        issue = Issue.create!(
          hospital_request: reservation.hospital_request, blood_unit: reservation.blood_unit,
          reservation: reservation, initiated_by: actor, state: "PendingConfirmation"
        )
        Audit.record!(action: "issue.initiated", record: issue, actor: actor)
        issue
      end
    rescue ActiveRecord::RecordNotUnique
      raise Bbms::Conflict.new("An issue is already pending for this reservation.")
    end
  end
end
