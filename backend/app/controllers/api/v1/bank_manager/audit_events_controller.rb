module Api
  module V1
    module BankManager
      # PRD §3: the manager reviews operational audit events of THEIR bank (read-only).
      # "Their bank" = events done by staff of this bank (actor_institution_id).
      class AuditEventsController < BaseController
        # GET /api/v1/bank_manager/audit_events?action_prefix=request.&page=1
        def index
          events = AuditEvent.where(actor_institution_id: bank.id).newest_first
          events = events.where("action LIKE ?", "#{AuditEvent.sanitize_sql_like(params[:action_prefix])}%") if params[:action_prefix].present?
          rows, meta = paged(events)
          rows = rows.to_a # read BEFORE recording this view

          # FR-43: reading audit history is itself recorded
          Audit.record!(actor: current_user, action: "audit.viewed", ip: request.remote_ip,
                        details: request.query_parameters.slice("action_prefix", "page").merge(scope: "bank"))

          # No IP addresses for managers: they only need what happened, by whom, and why
          render json: { audit_events: rows.map { |e| e.as_api_json.except(:ip_address) }, meta: meta }
        end
      end
    end
  end
end
