module Requests
  class ReserveUnits
    DEFAULT_HOLD_MINUTES = 30 # only when no rule set is active

    def self.call!(actor:, blood_request:, unit_ids:, ip: nil)
      ids = Array(unit_ids).map(&:to_i).uniq
      raise ServiceError.new("Select at least one unit", field: :unit_ids) if ids.empty?

      BloodRequest.transaction do
        blood_request.lock!
        raise ServiceError.new("Request is not open for reservation", field: :status, status: :conflict) unless BloodRequest::QUEUE_STATUSES.include?(blood_request.status)
        raise ServiceError.new("Too many units selected", field: :unit_ids) if ids.length > blood_request.quantity_remaining

        units = BloodUnit.for_bank(actor.institution_id).where(id: ids).lock.order(:expires_at, :id).to_a
        raise ServiceError.new("One or more units are unavailable", field: :unit_ids, status: :conflict) unless units.length == ids.length

        units.each { |unit| validate_unit!(unit, blood_request) }
        now = Time.current
        hold = (RuleSet.active_set&.reservation_minutes || DEFAULT_HOLD_MINUTES).minutes # FR-45: Admin > Rule settings
        reservations = units.map do |unit|
          reservation = Reservation.create!(
            blood_request: blood_request,
            blood_unit: unit,
            reserver: actor,
            reserved_at: now,
            expires_at: now + hold,
            status: "active"
          )
          unit.update!(status: "reserved")
          reservation
        end
        blood_request.quantity_reserved += reservations.length
        blood_request.status = blood_request.allocation_status
        blood_request.save!
        Audit.record!(
          actor: actor,
          action: "blood_request.units_reserved",
          entity: blood_request,
          ip: ip,
          details: {
            reservation_ids: reservations.map(&:id),
            unit_ids: units.map(&:id),
            blood_request_id: blood_request.id,
            request_status: blood_request.status
          }
        )
        reservations
      end
    rescue ActiveRecord::RecordNotUnique
      raise ServiceError.new("A selected unit was reserved first; refresh and try again", field: :unit_ids, status: :conflict)
    end

    def self.validate_unit!(unit, request)
      raise ServiceError.new("Unit is unavailable", field: :unit_ids, status: :conflict) unless unit.available_now?
      return if unit.blood_group == request.blood_group && unit.component_type == request.component_type

      raise ServiceError.new("Unit does not match the request's selected group and component", field: :unit_ids)
    end

    private_class_method :validate_unit!
  end
end
