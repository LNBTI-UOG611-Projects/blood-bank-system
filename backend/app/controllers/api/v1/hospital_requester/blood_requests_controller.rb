module Api
  module V1
    module HospitalRequester
      class BloodRequestsController < BaseController
        IDEMPOTENCY_STORE = ActiveSupport::Cache::MemoryStore.new

        def index
          requests = BloodRequest.for_hospital(hospital.id).order(created_at: :desc)
          requests = requests.where(status: params[:status]) if BloodRequest::STATUSES.include?(params[:status])
          render json: { blood_requests: requests.map { |blood_request| requester_json(blood_request) } }
        end

        def show
          render json: { blood_request: requester_json(scoped_requests.find(params[:id])) }
        end

        def create
          key = request.headers["Idempotency-Key"].to_s.first(100)
          cached = cached_request(key)
          return render json: { blood_request: requester_json(cached) }, status: :ok if cached

          blood_request = HospitalRequests::Create.call!(
            actor: current_user,
            attributes: request_params,
            ip: request.remote_ip
          )
          IDEMPOTENCY_STORE.write(cache_key(key), blood_request.id, expires_in: 15.minutes) if key.present?
          render json: { blood_request: requester_json(blood_request) }, status: :created
        end

        def cancel
          blood_request = HospitalRequests::Cancel.call!(
            actor: current_user,
            blood_request: scoped_requests.find(params[:id]),
            reason: params[:reason],
            ip: request.remote_ip
          )
          render json: { blood_request: requester_json(blood_request) }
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

        def requester_json(blood_request)
          {
            id: blood_request.id,
            submitted_at: blood_request.created_at,
            needed_by: blood_request.needed_by,
            blood_group: blood_request.blood_group,
            component_type: blood_request.component_type,
            quantity_requested: blood_request.quantity_requested,
            quantity_reserved: blood_request.quantity_reserved,
            quantity_issued: blood_request.quantity_issued,
            quantity_remaining: blood_request.quantity_remaining,
            urgency: blood_request.urgency,
            status: blood_request.status,
            ward: blood_request.ward,
            reference_code: blood_request.reference_code,
            note: blood_request.note,
            rejection_reason: blood_request.rejection_reason,
            cancellation_reason: blood_request.cancellation_reason,
            updated_at: blood_request.updated_at,
            history: requester_history(blood_request)
          }
        end

        def requester_history(blood_request)
          events = [{ status: "submitted", at: blood_request.created_at }]
          direct = AuditEvent.where(entity_type: "BloodRequest", entity_id: blood_request.id)
          related = AuditEvent.where("details ->> 'blood_request_id' = ?", blood_request.id.to_s)
          direct.or(related).order(:created_at, :id).each do |event|
            status = event.details["request_status"] || event.details["status"]
            events << { status: status, at: event.created_at } if BloodRequest::STATUSES.include?(status)
          end
          events << { status: blood_request.status, at: blood_request.updated_at } unless events.any? { |event| event[:status] == blood_request.status }
          events.uniq { |event| [event[:status], event[:at]&.to_i] }.sort_by { |event| event[:at] || Time.at(0) }
        end
      end
    end
  end
end
