module Api
  module V1
    module Technician
      class BloodRequestsController < BaseController
        def index
          Reservations::Expire.call!(bank_id: bank.id, actor: current_user)
          requests = scoped_requests.in_queue.includes(:hospital, reservations: :blood_unit).queue_order
          render json: { blood_requests: requests.map(&:as_technician_json) }
        end

        def show
          Reservations::Expire.call!(bank_id: bank.id, actor: current_user)
          blood_request = scoped_requests.includes(:hospital, reservations: :blood_unit).find(params[:id])
          candidates = BloodUnit.available
                                .for_bank(bank.id)
                                .where(
                                  blood_group: blood_request.blood_group,
                                  component_type: blood_request.component_type
                                )
                                .fefo
                                .limit(blood_request.quantity_remaining)
          render json: {
            blood_request: blood_request.as_technician_json,
            candidate_units: candidates.map(&:as_technician_json)
          }
        end

        def reserve
          reservations = Requests::ReserveUnits.call!(
            actor: current_user,
            blood_request: scoped_requests.find(params[:id]),
            unit_ids: params[:unit_ids],
            ip: request.remote_ip
          )
          render json: { reservations: reservations.map(&:as_technician_json) }, status: :created
        end
      end
    end
  end
end
