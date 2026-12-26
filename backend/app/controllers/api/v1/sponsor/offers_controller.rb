module Api
  module V1
    module Sponsor
      class OffersController < BaseController
        def index
          offers = scoped_offers.includes(camp: :blood_bank).newest_first
          offers = offers.where(status: params[:status]) if CampSponsorship::STATUSES.include?(params[:status])
          render json: { offers: offers.map(&:as_sponsor_json) }
        end

        def show
          render json: { offer: find_offer.as_sponsor_json(include_history: true) }
        end

        def create
          offer = Sponsorships::Create.call!(
            actor: current_user,
            attributes: offer_params,
            ip: request.remote_ip
          )
          render json: { offer: offer.as_sponsor_json(include_history: true) }, status: :created
        end

        def update
          offer = Sponsorships::Update.call!(
            actor: current_user,
            offer: find_offer,
            attributes: offer_params,
            ip: request.remote_ip
          )
          render json: { offer: offer.as_sponsor_json(include_history: true) }
        end

        def withdraw
          offer = Sponsorships::Withdraw.call!(
            actor: current_user,
            offer: find_offer,
            reason: params[:reason],
            ip: request.remote_ip
          )
          render json: { offer: offer.as_sponsor_json(include_history: true) }
        end

        private

        def scoped_offers
          current_sponsor.camp_sponsorships
        end

        def find_offer
          scoped_offers.includes(camp: :blood_bank).find(params[:id])
        end

        def offer_params
          params.require(:offer).permit(
            :camp_id,
            :support_type,
            :description,
            :quantity_detail,
            :delivery_date
          )
        end
      end
    end
  end
end
