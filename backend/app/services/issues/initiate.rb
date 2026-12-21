module Issues
  class Initiate
    def self.call!(actor:, reservation_ids:, ip: nil)
      ids = Array(reservation_ids).map(&:to_i).uniq
      raise ServiceError.new("Select at least one reservation", field: :reservation_ids) if ids.empty?

      BloodIssue.transaction do
        reservations = Reservation.active.includes(:blood_request, :blood_unit).where(id: ids).lock.to_a
        raise ServiceError.new("One or more reservations are unavailable", field: :reservation_ids, status: :conflict) unless reservations.length == ids.length

        issues = reservations.map do |reservation|
          validate_reservation!(reservation, actor)
          BloodIssue.create!(
            blood_request: reservation.blood_request,
            blood_unit: reservation.blood_unit,
            reservation: reservation,
            initiator: actor,
            initiated_at: Time.current,
            status: "initiated"
          )
        end
        Audit.record!(actor: actor, action: "blood_issue.initiated", ip: ip, details: { issue_ids: issues.map(&:id) })
        issues
      end
    rescue ActiveRecord::RecordNotUnique
      raise ServiceError.new("An issue already exists for a selected reservation", field: :reservation_ids, status: :conflict)
    end

    def self.validate_reservation!(reservation, actor)
      unit = reservation.blood_unit
      raise ServiceError.new("Reservation belongs to another bank", field: :reservation_ids, status: :forbidden) unless unit.blood_bank_id == actor.institution_id
      raise ServiceError.new("Reservation has expired", field: :reservation_ids, status: :conflict) if reservation.expired?
      return if unit.status == "reserved" && unit.screening_status == "passed" && unit.expires_at > Time.current

      raise ServiceError.new("Reserved unit is no longer issuable", field: :reservation_ids, status: :conflict)
    end

    private_class_method :validate_reservation!
  end
end
