module Inventory
  class Discard
    def self.call!(actor:, unit:, reason:, ip: nil)
      raise ServiceError.new("Discard reason is required", field: :reason) if reason.to_s.strip.blank?

      BloodUnit.transaction do
        unit.lock!
        raise ServiceError.new("This unit is terminal and cannot be discarded", field: :status, status: :conflict) if unit.terminal?

        release_reservation!(unit, actor)
        unit.update!(
          status: "discarded",
          discard_reason: reason.to_s.strip,
          discarder: actor,
          discarded_at: Time.current
        )
        Audit.record!(actor: actor, action: "blood_unit.discarded", entity: unit, reason: reason, ip: ip)
        unit
      end
    end

    def self.release_reservation!(unit, actor)
      reservation = unit.reservations.active.lock.first
      return unless reservation

      request = reservation.blood_request
      request.lock!
      reservation.update!(
        status: "cancelled",
        releaser: actor,
        release_reason: "Unit discarded",
        released_at: Time.current
      )
      request.quantity_reserved -= 1
      request.status = request.allocation_status
      request.save!
    end

    private_class_method :release_reservation!
  end
end
