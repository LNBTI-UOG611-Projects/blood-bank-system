module Api
  module V1
    module BankManager
      # FR-28 / FR-29: the request queue of the manager's bank, and the ONLY place priority can change.
      class BloodRequestsController < BaseController
        # GET /api/v1/bank_manager/blood_requests?view=queue|all&urgency=high&status=reserved&page=1
        #   view=queue (default): requests still in the queue, in queue order, with their position
        def index
          requests = BloodRequest.for_bank(bank.id).includes(:hospital)
          queue_view = params[:view] != "all"
          requests = requests.in_queue if queue_view
          requests = requests.where(urgency: params[:urgency]) if BloodRequest::URGENCIES.include?(params[:urgency])
          requests = requests.where(status: params[:status]) if BloodRequest::STATUSES.include?(params[:status])
          requests = queue_view ? requests.queue_order : requests.order(created_at: :desc, id: :desc)

          rows, meta = paged(requests)
          offset = (meta[:page] - 1) * meta[:per_page]
          render json: {
            blood_requests: rows.each_with_index.map { |r, i| request_json(r).merge(queue_position: queue_view ? offset + i + 1 : nil) },
            meta: meta
          }
        end

        # POST /api/v1/bank_manager/blood_requests/:id/change_priority  { "urgency": "high", "reason": "..." }
        def change_priority
          blood_request = BloodRequest.for_bank(bank.id).find(params[:id])
          Requests::ChangePriority.call!(actor: current_user, request: blood_request, urgency: params[:urgency].to_s,
                                         reason: params[:reason], ip: request.remote_ip)
          render json: { blood_request: request_json(blood_request.reload) }
        end

        private

        # Ward and reference code are non-identifying by design (FR-04); no patient data exists to show
        def request_json(r)
          r.slice(:id, :hospital_id, :blood_group, :component_type, :quantity_requested, :quantity_reserved,
                  :quantity_issued, :urgency, :status, :ward, :reference_code, :note, :needed_by,
                  :tier_entered_at, :created_at)
           .merge(hospital_name: r.hospital&.name, quantity_remaining: r.quantity_remaining,
                  waiting_minutes: ((Time.current - r.tier_entered_at) / 60).floor)
        end
      end
    end
  end
end
