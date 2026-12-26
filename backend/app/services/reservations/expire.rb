module Reservations
  class Expire
    def self.call!(bank_id:, actor: nil)
      Reservation.active
                 .joins(:blood_unit)
                 .where(blood_units: { blood_bank_id: bank_id })
                 .where("reservations.expires_at <= ?", Time.current)
                 .find_each { |reservation| expire_one!(reservation, actor) }
    end

    def self.expire_one!(reservation, actor)
      Reservation.transaction do
        reservation.lock!
        return unless reservation.status == "active" && reservation.expired?

        unit = reservation.blood_unit
        request = reservation.blood_request
        unit.lock!
        request.lock!
        reservation.update!(status: "expired", released_at: Time.current, release_reason: "Synthetic 30-minute hold expired")
        unit.update!(status: unit.screening_status == "passed" && unit.expires_at > Time.current ? "available" : "quarantined")
        request.quantity_reserved -= 1
        request.status = request.allocation_status
        request.save!
        Audit.record!(
          actor: actor,
          action: "reservation.expired",
          entity: reservation,
          details: { blood_request_id: request.id, request_status: request.status }
        )
      end
    end

    private_class_method :expire_one!
  end
end
