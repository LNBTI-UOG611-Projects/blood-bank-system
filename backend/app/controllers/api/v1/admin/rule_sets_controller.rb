# FR-45 (Should): versioned synthetic rule sets. Activation is audited; prior
# versions stay traceable through records that reference them.
module Api
  module V1
    module Admin
      class RuleSetsController < BaseController
        def index
          render json: RuleSet.order(created_at: :desc).map { |r| View.rule_set(r) }
        end

        def create
          p = params.require(:rule_set).permit(:version, :label, values: {})
          rs = ApplicationRecord.transaction do
            r = RuleSet.create!(version: p[:version], label: p[:label], values: p[:values].to_h, active: false)
            Audit.record!(action: "rule_set.created", record: r, changes: { version: r.version })
            r
          end
          render json: View.rule_set(rs), status: :created
        end

        def activate
          rs = RuleSet.find(params[:id])
          ApplicationRecord.transaction do
            previous = RuleSet.active&.version
            rs.activate!(actor: current_user)
            Audit.record!(action: "rule_set.activated", record: rs, changes: { from: previous, to: rs.version })
          end
          render json: View.rule_set(rs)
        end
      end
    end
  end
end
