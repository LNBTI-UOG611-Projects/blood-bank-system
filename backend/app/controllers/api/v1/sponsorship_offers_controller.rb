# FR-11/FR-12, PRD §5.4.
module Api
  module V1
    class SponsorshipOffersController < ApplicationController
      def index
        offers =
          if current_user.sponsor?
            current_user.sponsor.sponsorship_offers
          else
            allow!(:camp_manager)
            SponsorshipOffer.joins(:camp).where(camps: { blood_bank_id: current_user.blood_bank_id })
          end
        offers = offers.where(camp_id: params[:camp_id]) if params[:camp_id].present?
        render json: offers.includes(:camp, :sponsor).order(created_at: :desc).map { |o| View.offer(o) }
      end

      def show
        render json: View.offer(visible_offer, history: true)
      end

      def create
        allow!(:sponsor)
        camp = Camp.published.find(params.require(:offer)[:camp_id])
        offer = ApplicationRecord.transaction do
          o = current_user.sponsor.sponsorship_offers.create!(offer_params.merge(camp: camp, status: "Proposed"))
          o.state_transitions.create!(to_state: "Proposed", actor: current_user, created_at: Time.current)
          Audit.record!(action: "offer.proposed", record: o)
          o
        end
        render json: View.offer(offer), status: :created
      end

      # Sponsor edits only while Proposed.
      def update
        allow!(:sponsor)
        offer = own_offer
        raise Bbms::Error.new("Only Proposed offers can be edited.") unless offer.status == "Proposed"
        offer.update!(offer_params)
        render json: View.offer(offer)
      end

      def withdraw
        allow!(:sponsor)
        move(own_offer, "Withdrawn")
      end

      def accept
        allow!(:camp_manager)
        move(bank_offer, "Accepted")
      end

      def decline
        allow!(:camp_manager)
        raise Bbms::Error.new("A reason is required to decline.") if params[:reason].blank?
        move(bank_offer, "Declined")
      end

      def fulfil
        allow!(:camp_manager)
        move(bank_offer, "Fulfilled")
      end

      private

      def move(offer, to)
        ApplicationRecord.transaction do
          offer.lock!
          offer.transition_to!(to, actor: current_user, reason: params[:reason],
                               attrs: params[:reason] ? { decision_reason: params[:reason] } : {})
          Audit.record!(action: "offer.#{to.downcase}", record: offer, reason: params[:reason])
        end
        render json: View.offer(offer, history: true)
      end

      def own_offer = current_user.sponsor.sponsorship_offers.find(params[:id])

      def bank_offer
        offer = SponsorshipOffer.find(params[:id])
        scoped!(offer, offer.camp.blood_bank_id)
      end

      def visible_offer
        return own_offer if current_user.sponsor?

        allow!(:camp_manager)
        bank_offer
      end

      def offer_params
        params.require(:offer).permit(:description, :quantity_detail, :delivery_detail)
      end
    end
  end
end
