module Issues
  class Confirm
    def self.call!(actor:, issue:, ip: nil)
      BloodIssue.transaction do
        issue.lock!
        raise ServiceError.new("Issue is no longer awaiting confirmation", field: :status, status: :conflict) unless issue.status == "initiated"
        raise ServiceError.new("A different technician must confirm", field: :confirmed_by, status: :forbidden) if issue.initiated_by == actor.id

        reservation = issue.reservation
        unit = issue.blood_unit
        request = issue.blood_request
        reservation.lock!
        unit.lock!
        request.lock!
        validate_current_state!(reservation, unit, actor)

        issue.update!(
          confirmer: actor,
          confirmed_at: Time.current,
          status: "confirmed",
          outcome: "issued"
        )
        reservation.update!(status: "issued")
        unit.update!(status: "issued")
        request.quantity_reserved -= 1
        request.quantity_issued += 1
        request.status = request.allocation_status
        request.save!
        Audit.record!(
          actor: actor,
          action: "blood_issue.confirmed",
          entity: issue,
          ip: ip,
          details: {
            initiated_by: issue.initiated_by,
            confirmed_by: actor.id,
            blood_request_id: request.id,
            request_status: request.status
          }
        )
        issue
      end
    end

    def self.validate_current_state!(reservation, unit, actor)
      raise ServiceError.new("Issue belongs to another bank", field: :base, status: :forbidden) unless unit.blood_bank_id == actor.institution_id
      raise ServiceError.new("Reservation is no longer active", field: :reservation, status: :conflict) unless reservation.status == "active"
      raise ServiceError.new("Reservation has expired", field: :reservation, status: :conflict) if reservation.expired?
      return if unit.status == "reserved" && unit.screening_status == "passed" && unit.expires_at > Time.current

      raise ServiceError.new("Unit is no longer issuable", field: :blood_unit, status: :conflict)
    end

    private_class_method :validate_current_state!
  end
end
