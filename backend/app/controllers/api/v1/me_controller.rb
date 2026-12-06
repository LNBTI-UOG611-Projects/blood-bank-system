# Donor and sponsor self-service (own records only — AC-05).
module Api
  module V1
    class MeController < ApplicationController
      before_action -> { allow!(:donor) }, except: %i[sponsor_profile update_sponsor_profile]
      before_action -> { allow!(:sponsor) }, only: %i[sponsor_profile update_sponsor_profile]

      def donor_profile
        render json: View.donor(own_donor)
      end

      # FR-05: preference changes record consent source/time and take effect on the next attempt.
      def update_donor_profile
        donor = own_donor
        p = params.require(:donor).permit(:display_name, :phone, :district, :communication_preference, :do_not_contact)
        ApplicationRecord.transaction do
          donor.assign_attributes(p)
          if donor.communication_preference_changed? || donor.do_not_contact_changed?
            donor.consent_source = "donor self-service"
            donor.consent_recorded_at = Time.current
          end
          donor.save!
          Audit.record!(action: "donor.preferences_updated", record: donor,
                        changes: donor.saved_changes.slice("communication_preference", "do_not_contact"))
        end
        render json: View.donor(donor)
      end

      def donations
        render json: own_donor.donations.includes(:camp, :blood_bank).order(collected_at: :desc).map { |d| View.own_donation(d) }
      end

      def messages
        msgs = own_donor.campaign_messages.includes(:campaign).where(state: %w[SimulatedDelivered Replied]).order(created_at: :desc)
        render json: msgs.map { |m|
          m.slice(:id, :state, :response, :responded_at, :last_attempt_at)
           .merge(campaign: m.campaign.name, body: m.campaign.template, simulated: true)
        }
      end

      def respond_to_message
        message = own_donor.campaign_messages.find(params[:id])
        response = params.require(:response)
        raise Bbms::Error.new("This message cannot be answered.") unless message.state.in?(%w[SimulatedDelivered Replied])

        ApplicationRecord.transaction do
          message.update!(state: "Replied", response: response, responded_at: Time.current)
          Audit.record!(action: "message.replied", record: message, changes: { response: response })
        end
        render json: message.slice(:id, :state, :response, :responded_at)
      end

      def registrations
        regs = own_donor.camp_registrations.includes(:camp).order(created_at: :desc)
        render json: regs.map { |r| r.slice(:id, :status, :created_at).merge(camp: View.public_camp(r.camp)) }
      end

      def sponsor_profile
        render json: View.sponsor(own_sponsor)
      end

      def update_sponsor_profile
        sponsor = own_sponsor
        sponsor.update!(params.require(:sponsor).permit(:display_name, :contact_phone, :contact_email, :kind))
        render json: View.sponsor(sponsor)
      end

      private

      def own_donor = current_user.donor || raise(ActiveRecord::RecordNotFound)
      def own_sponsor = current_user.sponsor || raise(ActiveRecord::RecordNotFound)
    end
  end
end
