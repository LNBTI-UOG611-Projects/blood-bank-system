module Api
  module V1
    module CampManager
      # FR-08, FR-09: the Camp manager plans camps and submits them for approval.
      class CampsController < ApplicationController
        before_action -> { require_role!(:camp_manager) }
        before_action :set_camp, only: %i[update submit]

        # GET /api/v1/camp_manager/camps  (only this blood bank's camps)
        def index
          camps = BloodCamp.for_bank(current_user.institution_id).includes(:blood_bank).newest_first
          render json: { camps: camps.map(&:as_api_json) }
        end

        # POST /api/v1/camp_manager/camps  (always created as a draft)
        def create
          camp = Camps.create_draft!(actor: current_user, attrs: camp_params, ip: request.remote_ip)
          render json: { camp: camp.as_api_json }, status: :created
        end

        # PATCH /api/v1/camp_manager/camps/:id  (drafts only)
        def update
          camp = Camps.update_draft!(actor: current_user, camp: @camp, attrs: camp_params, ip: request.remote_ip)
          render json: { camp: camp.as_api_json }
        end

        # POST /api/v1/camp_manager/camps/:id/submit  (draft -> pending_approval)
        def submit
          camp = Camps.submit!(actor: current_user, camp: @camp, ip: request.remote_ip)
          render json: { camp: camp.as_api_json }
        end

        private

        # A camp of another blood bank looks like "not found" (FR-03)
        def set_camp
          @camp = BloodCamp.for_bank(current_user.institution_id).find(params[:id])
        end

        def camp_params
          params.expect(camp: [:name, :venue, :district, :starts_at, :ends_at, :expected_donors,
                               :capacity, :organiser_name, :organiser_phone])
        end
      end
    end
  end
end