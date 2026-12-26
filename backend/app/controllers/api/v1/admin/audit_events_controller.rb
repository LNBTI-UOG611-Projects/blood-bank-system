module Api
  module V1
    module Admin
      # FR-43: the Admin reads the audit log (read-only — there is no create/update/delete here).
      class AuditEventsController < ApplicationController
        PER_PAGE = 50
        FILTERS  = %w[action_prefix outcome actor_id entity_type entity_id from to page per_page].freeze

        before_action -> { require_role!(:admin) }

        # GET /api/v1/admin/audit_events?action_prefix=user.&outcome=denied&actor_id=1&entity_type=User&entity_id=5&from=2026-12-01&to=2026-12-08&page=1
        def index
          events = AuditEvent.newest_first
          events = events.where("action LIKE ?", "#{AuditEvent.sanitize_sql_like(params[:action_prefix])}%") if params[:action_prefix].present?
          events = events.where(outcome: params[:outcome]) if params[:outcome].present?
          events = events.where(actor_id: params[:actor_id]) if params[:actor_id].present?
          events = events.where(entity_type: params[:entity_type]) if params[:entity_type].present?
          events = events.where(entity_id: params[:entity_id]) if params[:entity_id].present?
          events = events.where(created_at: Date.parse(params[:from]).beginning_of_day..) if params[:from].present?
          events = events.where(created_at: ..Date.parse(params[:to]).end_of_day) if params[:to].present?

          page  = [params[:page].to_i, 1].max
          size  = per_page(PER_PAGE)
          total = events.count
          rows  = events.offset((page - 1) * size).limit(size).to_a # read BEFORE recording this view

          # FR-43: reading the audit log is itself recorded
          Audit.record!(actor: current_user, action: "audit.viewed", ip: request.remote_ip,
                        details: request.query_parameters.slice(*FILTERS))

          render json: {
            audit_events: rows.map(&:as_api_json),
            meta: { page: page, per_page: size, total: total, pages: (total / size.to_f).ceil }
          }
        rescue Date::Error
          render json: { error: "Dates must look like 2026-12-08" }, status: :bad_request
        end
      end
    end
  end
end
