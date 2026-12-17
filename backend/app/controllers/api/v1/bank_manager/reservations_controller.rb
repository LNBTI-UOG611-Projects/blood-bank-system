module Api
  module V1
    module BankManager
      # FR-31 / FR-33: reservations at the manager's bank, and the manager's justified release.
      class ReservationsController < BaseController
        # GET /api/v1/bank_manager/reservations?status=active&page=1  (default: active, ending soonest first)
        def index
          reservations = Reservation.joins(:blood_unit).where(blood_units: { blood_bank_id: bank.id })
                                    .includes(:blood_unit, :reserver, blood_request: :hospital)
          status = Reservation::STATUSES.include?(params[:status]) ? params[:status] : "active"
          reservations = reservations.where(status: status)
          reservations = status == "active" ? reservations.order(:expires_at, :id) : reservations.order(reserved_at: :desc, id: :desc)

          rows, meta = paged(reservations)
          render json: { reservations: rows.map { |r| reservation_json(r) }, meta: meta }
        end

        # POST /api/v1/bank_manager/reservations/:id/release  { "reason": "..." }
        def release
          reservation = Reservation.joins(:blood_unit).where(blood_units: { blood_bank_id: bank.id }).find(params[:id])
          Requests::ReleaseReservation.call!(actor: current_user, reservation: reservation, reason: params[:reason], ip: request.remote_ip)
          render json: { reservation: reservation_json(reservation.reload) }
        end

        private

        def reservation_json(r)
          unit = r.blood_unit
          req = r.blood_request
          r.slice(:id, :status, :reserved_at, :expires_at, :release_reason, :released_at).merge(
            minutes_left: r.active? ? ((r.expires_at - Time.current) / 60).ceil : nil,
            reserved_by_name: r.reserver&.full_name,
            blood_unit: unit.slice(:id, :unit_code, :blood_group, :component_type, :expires_at, :status),
            blood_request: req.slice(:id, :reference_code, :urgency, :status, :quantity_requested, :quantity_reserved, :quantity_issued)
                              .merge(hospital_name: req.hospital&.name)
          )
        end
      end
    end
  end
end
