module Inventory
  class RecordScreening
    def self.call!(actor:, unit:, attributes:, ip: nil)
      status = attributes[:status].to_s
      raise ServiceError.new("Unknown screening status", field: :status) unless ScreeningEvent::STATUSES.include?(status)
      raise ServiceError.new("Terminal units cannot be screened", field: :status, status: :conflict) if unit.terminal?

      BloodUnit.transaction do
        unit.lock!
        release_reservation!(unit, actor, "Screening changed to #{status}") unless status == "passed"

        event = ScreeningEvent.create!(
          blood_unit: unit,
          status: status,
          source_reference: attributes[:source_reference],
          correction_reason: attributes[:correction_reason],
          recorder: actor,
          recorded_at: Time.current
        )
        next_state = if status == "passed"
          unit.expires_at > Time.current ? "available" : "expired"
        elsif status == "failed"
          "quarantined"
        else
          "pending_screening"
        end
        unit.update!(screening_status: status, status: next_state)
        Audit.record!(
          actor: actor,
          action: "blood_unit.screening_recorded",
          entity: unit,
          ip: ip,
          details: { screening_event_id: event.id, screening_status: status, unit_status: next_state }
        )
        unit
      end
    end

    def self.release_reservation!(unit, actor, reason)
      reservation = unit.reservations.active.lock.first
      return unless reservation

      request = reservation.blood_request
      request.lock!
      reservation.update!(status: "cancelled", releaser: actor, release_reason: reason, released_at: Time.current)
      request.quantity_reserved -= 1
      request.status = request.allocation_status
      request.save!
      Audit.record!(
        actor: actor,
        action: "blood_request.reservation_invalidated",
        entity: request,
        reason: reason,
        details: { request_status: request.status, reservation_id: reservation.id }
      )
    end

    private_class_method :release_reservation!
  end
end
