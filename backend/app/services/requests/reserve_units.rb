# FR-19/FR-20: reserve a human-selected candidate set, FEFO-ordered, atomically.
# Rechecks request ownership/scope, balance, unit state, screening, expiry and
# competing reservations under row locks. Concurrent losers get a Conflict (AC-12).
module Requests
  class ReserveUnits
    RESERVABLE_STATES = %w[WaitingForStock PartiallyReserved UnderReview].freeze

    def self.call(...) = new(...).call

    def initialize(request:, unit_ids:, actor:)
      @request = request
      @unit_ids = Array(unit_ids).map(&:to_i).uniq
      @actor = actor
    end

    def call
      raise Bbms::Error.new("Select at least one unit.") if @unit_ids.empty?

      ApplicationRecord.transaction do
        @request.lock!
        unless RESERVABLE_STATES.include?(@request.state)
          raise Bbms::Conflict.new("Request is #{@request.state}; it cannot take new reservations.")
        end
        if @unit_ids.size > @request.remaining_quantity
          raise Bbms::QuantityInvariant.new("Only #{@request.remaining_quantity} unit(s) remain on this request.")
        end

        # Lock in a stable order to avoid deadlocks, then FEFO for reservation order.
        units = BloodUnit.where(id: @unit_ids).order(:id).lock.to_a
        raise Bbms::Conflict.new("Unit changed or was reserved first. Refresh and reselect.") if units.size != @unit_ids.size

        now = Time.current
        units.sort_by { |u| [u.expires_at || now, u.unit_code] }.map do |unit|
          check_unit!(unit, now)
          reservation = Reservation.create!(
            hospital_request: @request, blood_unit: unit, state: "Active",
            expires_at: now + Rails.configuration.x.bbms.reservation_minutes.minutes, created_by: @actor
          )
          unit.transition_to!("Reserved", actor: @actor, reason: "Reserved for request ##{@request.id}")
          Audit.record!(action: "reservation.created", record: reservation, actor: @actor,
                        changes: { request_id: @request.id, unit_id: unit.id, expires_at: reservation.expires_at })
          reservation
        end.tap { SyncState.call(@request, actor: @actor, reason: "Units reserved") }
      end
    rescue ActiveRecord::RecordNotUnique, ActiveRecord::StaleObjectError
      raise Bbms::Conflict.new("Unit changed or was reserved first. Refresh and reselect.")
    end

    private

    def check_unit!(unit, now)
      raise Bbms::Forbidden if unit.blood_bank_id != @request.blood_bank_id || unit.blood_bank_id != @actor.blood_bank_id

      reasons = unit.block_reasons(now)
      if unit.blood_group != @request.blood_group || unit.component != @request.component
        reasons << "group/component does not match the request"
      end
      reasons << "unit already has an active reservation" if unit.reservations.active.exists?
      return if reasons.empty?

      raise Bbms::HardBlock.new("Unit #{unit.unit_code} is unavailable: #{reasons.join(', ')}.", reasons: reasons)
    end
  end
end
