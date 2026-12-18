module Api
  module V1
    module Admin
      # FR-45: versions of the synthetic operational rules (expiry days, low-stock thresholds …).
      class RuleSetsController < ApplicationController
        before_action -> { require_role!(:admin) }
        before_action :set_rule_set, only: %i[show update activate destroy]

        # GET /api/v1/admin/rule_sets — every version, newest first, plus the keys and limits for the form
        def index
          render json: {
            rule_sets: RuleSet.includes(:creator, :activator).newest_first.map(&:as_api_json),
            defaults: RuleSet::DEFAULT_SETTINGS,
            limits: RuleSet::LIMITS.transform_values { |r| { min: r.min, max: r.max } },
            usage: BloodUnit.group(:rule_set_id).count # how many units used each version (traceability)
          }
        end

        def show
          render json: { rule_set: @rule_set.as_api_json }
        end

        # POST /api/v1/admin/rule_sets  { "rule_set": { "label": "...", "from_id": 2 } }  → a new DRAFT
        def create
          attrs = params.expect(rule_set: [:label, :from_id])
          from = attrs[:from_id].present? ? RuleSet.find(attrs[:from_id]) : nil
          rule_set = RuleSets.create_draft!(actor: current_user, label: attrs[:label], from: from, ip: request.remote_ip)
          render json: { rule_set: rule_set.as_api_json }, status: :created
        end

        # PATCH /api/v1/admin/rule_sets/:id  { "rule_set": { "label": "...", "settings": { ... } } }  (drafts only)
        def update
          rule_set = RuleSets.update_draft!(actor: current_user, rule_set: @rule_set, attrs: update_params, ip: request.remote_ip)
          render json: { rule_set: rule_set.as_api_json }
        end

        # POST /api/v1/admin/rule_sets/:id/activate  { "reason": "..." }
        def activate
          rule_set = RuleSets.activate!(actor: current_user, rule_set: @rule_set, reason: params[:reason], ip: request.remote_ip)
          render json: { rule_set: rule_set.as_api_json }
        end

        # DELETE /api/v1/admin/rule_sets/:id  (drafts only — they were never used)
        def destroy
          RuleSets.discard_draft!(actor: current_user, rule_set: @rule_set, ip: request.remote_ip)
          head :no_content
        end

        private

        def set_rule_set
          @rule_set = RuleSet.find(params[:id])
        end

        # settings is a nested object of numbers, so it is read as a plain hash and cleaned by the model
        def update_params
          rs = params.require(:rule_set)
          attrs = {}
          attrs[:label] = rs[:label].to_s if rs.key?(:label)
          attrs[:settings] = rs[:settings].respond_to?(:to_unsafe_h) ? rs[:settings].to_unsafe_h : rs[:settings].to_h if rs.key?(:settings)
          attrs
        end
      end
    end
  end
end
