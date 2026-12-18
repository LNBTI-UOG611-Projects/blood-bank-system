module Requests
  # FR-33 / FR-21: a Blood Bank Manager releases a still-valid, UNISSUED reservation, with a reason.
  # The unit goes back to Available ONLY if it is still valid (screening passed, not expired, PRD §5.2).
  # An expired unit becomes Expired instead. Issued units are never touched.
  module ReleaseReservation
    module_function

    def call!(actor:, reservation:, reason:, ip: nil)
      raise ServiceError.new("Only a blood bank manager can release a reservation", field: :base) unless actor.role == "bank_manager"
      raise ServiceError.new("Give a reason (at least 5 characters)", field: :reason) if reason.to_s.strip.length < 5

      Reservation.transaction do
        # Lock in a fixed order (request → reservation → unit) so two people cannot deadlock
        request = BloodRequest.lock.find(reservation.blood_request_id)
        reservation.lock!
        unit = BloodUnit.lock.find(reservation.blood_unit_id)

        raise ServiceError.new("This reservation belongs to another blood bank", field: :base) if unit.blood_bank_id != actor.institution_id
        raise ServiceError.new("Only an active reservation can be released (this one is #{reservation.status})", field: :base) unless reservation.active?

        now = Time.current
        reservation.update!(status: "cancelled", released_by: actor.id, release_reason: reason.strip, released_at: now)

        unit_to =
          if unit.status != "reserved" then unit.status            # already blocked by something else: leave it
          elsif unit.expired? then "expired"                        # expiry reached: terminal
          elsif unit.screening_status == "passed" then "available"  # still valid: back to stock
          else "quarantined"                                        # conflicting data: block it (§5.2)
          end
        unit_from = unit.status
        unit.update!(status: unit_to) if unit_to != unit_from

        request_from = request.status
        request.quantity_reserved -= 1
        request.status = request.allocation_status
        request.save!

        Audit.record!(actor: actor, action: "reservation.released", entity: reservation, reason: reason.strip, ip: ip,
                      details: { blood_request_id: request.id, blood_unit_id: unit.id,
                                 unit_status: { from: unit_from, to: unit.status },
                                 request_status: { from: request_from, to: request.status } })
      end
      reservation
    end
  end
end
