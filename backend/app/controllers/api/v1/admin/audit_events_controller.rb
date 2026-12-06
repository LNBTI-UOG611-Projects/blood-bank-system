# FR-43: read-only audit history; the read itself is audited.
module Api
  module V1
    module Admin
      class AuditEventsController < BaseController
        def index
          events = AuditEvent.includes(:actor).order(created_at: :desc, id: :desc)
          events = events.where(action: params[:action_name]) if params[:action_name].present?
          events = events.where(outcome: params[:outcome]) if params[:outcome].present?
          events = events.where(auditable_type: params[:entity]) if params[:entity].present?
          events = events.where(actor_id: params[:actor_id]) if params[:actor_id].present?
          page = [params.fetch(:page, 1).to_i, 1].max
          rows = events.offset((page - 1) * 50).limit(50).to_a
          Audit.record!(action: "audit.viewed", changes: params.permit(:action_name, :outcome, :entity, :actor_id, :page).to_h)
          render json: { page: page, events: rows.map { |e| View.audit(e) } }
        end
      end
    end
  end
end
