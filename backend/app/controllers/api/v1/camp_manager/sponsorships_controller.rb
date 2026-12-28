module Api
  module V1
    module CampManager
      # FR-12: the Camp manager reviews sponsor offers for camps of their own blood bank.
      class SponsorshipsController < ApplicationController
        before_action -> { require_role!(:camp_manager) }

        # GET /api/v1/camp_manager/sponsorships
        def index
          render json: { sponsorships: CampSponsors.list(current_user).map(&:as_api_json) }
        end

        # POST /api/v1/camp_manager/sponsorships/:id/decide  { "decision": "accepted" | "declined" }
        def decide
          offer = CampSponsors.find_offer(current_user, params[:id])
          offer = CampSponsors.decide!(actor: current_user, offer: offer, decision: params[:decision],
                                       ip: request.remote_ip)
          render json: { sponsorship: offer.as_api_json }
        end
      end
    end
  end
end