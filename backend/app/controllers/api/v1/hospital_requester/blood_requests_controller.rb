module Api
  module V1
    module HospitalRequester
      class BloodRequestsController < BaseController
        IDEMPOTENCY_STORE = ActiveSupport::Cache::MemoryStore.new

        def index
          requests = BloodRequest.for_hospital(hospital.id).newest_first
          requests = requests.where(status: params[:status]) if BloodRequest::STATUSES.include?(params[:status])
          render json: { blood_requests: requests.map(&:as_requester_json) }
        end

        def show
          render json: { blood_request: scoped_requests.find(params[:id]).as_requester_json }
        end

        def create
          key = request.headers["Idempotency-Key"].to_s.first(100)
          cached = cached_request(key)
          return render json: { blood_request: cached.as_requester_json }, status: :ok if cached

          blood_request = HospitalRequests::Create.call!(
            actor: current_user,
            attributes: request_params,
            ip: request.remote_ip
          )
          IDEMPOTENCY_STORE.write(cache_key(key), blood_request.id, expires_in: 15.minutes) if key.present?
          render json: { blood_request: blood_request.as_requester_json }, status: :created
        end

        def cancel
          blood_request = HospitalRequests::Cancel.call!(
            actor: current_user,
            blood_request: scoped_requests.find(params[:id]),
            reason: params[:reason],
            ip: request.remote_ip
          )
          render json: { blood_request: blood_request.as_requester_json }
        end

        private

        def scoped_requests
          BloodRequest.for_hospital(hospital.id)
        end

        def request_params
          params.require(:blood_request).permit(
            :blood_bank_id,
            :ward,
            :reference_code,
            :blood_group,
            :component_type,
            :quantity_requested,
            :urgency,
            :needed_by,
            :note
          )
        end

        def cache_key(key)
          "hospital-requester/#{current_user.id}/create/#{key}"
        end

        def cached_request(key)
          return if key.blank?

          id = IDEMPOTENCY_STORE.read(cache_key(key))
          scoped_requests.find_by(id: id) if id
        end
      end
    end
  end
end
