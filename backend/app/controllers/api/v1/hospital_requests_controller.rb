# FR-25–FR-33.
module Api
  module V1
    class HospitalRequestsController < ApplicationController
      def index
        if current_user.hospital_requester?
          reqs = HospitalRequest.where(hospital_id: current_user.hospital_id).order(submitted_at: :desc)
          return render(json: reqs.includes(:hospital, :blood_bank).map { |r| View.request(r, staff: false) })
        end

        allow!(:technician, :bank_manager)
        reqs = HospitalRequest.where(blood_bank_id: current_user.blood_bank_id).includes(:hospital, :blood_bank)
        reqs = params[:scope] == "all" ? reqs.order(submitted_at: :desc) : reqs.open.queue_order
        render json: reqs.limit(200).map { |r| View.request(r, staff: true) }
      end

      def show
        req = HospitalRequest.find(params[:id])
        if current_user.hospital_requester?
          scoped!(req, req.hospital_id)
          return render(json: View.request(req, staff: false))
        end
        allow!(:technician, :bank_manager)
        scoped!(req, req.blood_bank_id)
        render json: View.request(req, staff: true)
      end

      def create
        allow!(:hospital_requester)
        attrs = params.require(:request).permit(:blood_bank_id, :blood_group, :component, :quantity_requested,
                                                :urgency, :reference_code, :note)
        req = Requests::Submit.call(requester: current_user, attrs: attrs,
                                    idempotency_key: request.headers["Idempotency-Key"])
        render json: View.request(req, staff: false), status: :created
      end

      def cancel
        req = HospitalRequest.find(params[:id])
        if current_user.hospital_requester?
          scoped!(req, req.hospital_id)
          Requests::Cancel.request!(request: req, actor: current_user, reason: params[:reason])
          return render(json: View.request(req.reload, staff: false))
        end
        allow!(:technician, :bank_manager)
        scoped!(req, req.blood_bank_id)
        Requests::Cancel.close!(request: req, actor: current_user, reason: params[:reason])
        render json: View.request(req.reload, staff: true)
      end

      def review
        allow!(:technician)
        render json: View.request(Requests::BeginReview.call(request: bank_request, actor: current_user), staff: true)
      end

      def reject
        allow!(:technician, :bank_manager)
        req = Requests::Transition.call(request: bank_request, to: "Rejected", actor: current_user, reason: params[:reason])
        render json: View.request(req, staff: true)
      end

      def priority
        allow!(:bank_manager)
        req = Requests::ChangePriority.call(request: bank_request, actor: current_user,
                                            urgency: params.require(:urgency), reason: params[:reason])
        render json: View.request(req, staff: true)
      end

      # FR-19: valid candidate units for this request, FEFO-ordered for human review.
      def candidates
        allow!(:technician)
        req = bank_request
        units = BloodUnit.available.where(blood_bank_id: req.blood_bank_id, blood_group: req.blood_group,
                                          component: req.component).fefo.includes(:screening_event, :rule_set)
        render json: { remaining: req.remaining_quantity, units: units.map { |u| View.unit(u) },
                       note: "FEFO ordering only. Compatibility is a human decision." }
      end

      def reserve
        allow!(:technician)
        req = bank_request
        Requests::ReserveUnits.call(request: req, unit_ids: params.require(:unit_ids), actor: current_user)
        render json: View.request(req.reload, staff: true)
      end

      private

      def bank_request
        req = HospitalRequest.find(params[:id])
        scoped!(req, req.blood_bank_id)
      end
    end
  end
end
