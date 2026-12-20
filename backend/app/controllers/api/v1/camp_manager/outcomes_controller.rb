module Api
  module V1
    module CampManager
      # FR-09: the Camp manager records the outcome of a published camp.
      class OutcomesController < ApplicationController
        before_action -> { require_role!(:camp_manager) }

        # GET /api/v1/camp_manager/outcomes  (published and completed camps of this blood bank)
        def index
          camps = CampOutcomes.list(current_user)
          render json: { camps: camps.map { |c| row(c) } }
        end

        # PATCH /api/v1/camp_manager/outcomes/:id  { "attended_count": 120 }
        def update
          camp = BloodCamp.for_bank(current_user.institution_id).find(params[:id])
          camp = CampOutcomes.record!(actor: current_user, camp: camp,
                                      attended_count: params[:attended_count], ip: request.remote_ip)
          render json: { camp: row(camp) }
        end

        private

        def row(camp)
          camp.as_api_json.merge(CampOutcomes.counts(camp))
        end
      end
    end
  end
end