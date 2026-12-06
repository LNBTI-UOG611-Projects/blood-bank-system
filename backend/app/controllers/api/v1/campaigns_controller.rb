# FR-36–FR-39 (call-ups, Medical Officer) and simulated camp notices (Camp Manager).
module Api
  module V1
    class CampaignsController < ApplicationController
      before_action -> { allow!(:medical_officer, :camp_manager) }

      def index
        campaigns = Campaign.where(blood_bank_id: current_user.blood_bank_id).where(kind: own_kind)
        render json: campaigns.order(created_at: :desc).map { |c| View.campaign(c) }
      end

      def show
        render json: View.campaign(scoped_campaign, messages: true)
      end

      # Candidate list for human review. Never labelled as eligibility.
      def candidates
        allow!(:medical_officer)
        result = Campaigns::Candidates.call(blood_bank_id: current_user.blood_bank_id, blood_group: params[:blood_group])
        render json: result.merge(
          label: "Candidate list — human review required. Not an eligibility decision.",
          rows: result[:rows].map { |r| r.merge(donor: View.donor(r[:donor]).slice(:id, :display_name, :blood_group, :district)) }
        )
      end

      def create
        p = params.require(:campaign).permit(:name, :template, :blood_group_filter, :camp_id)
        if current_user.camp_manager?
          camp = Camp.find(p.require(:camp_id))
          scoped!(camp, camp.blood_bank_id)
        end
        campaign = ApplicationRecord.transaction do
          c = Campaign.create!(p.merge(kind: own_kind, blood_bank_id: current_user.blood_bank_id, created_by: current_user,
                                       rule_set: current_user.medical_officer? ? RuleSet.active! : nil))
          Audit.record!(action: "campaign.created", record: c)
          c
        end
        render json: View.campaign(campaign), status: :created
      end

      def confirm
        campaign = scoped_campaign
        donor_ids = if campaign.kind == "camp_notice"
                      campaign.camp.camp_registrations.where.not(status: "Cancelled").pluck(:donor_id)
                    else
                      params.require(:donor_ids)
                    end
        Campaigns::ConfirmRecipients.call(campaign: campaign, donor_ids: donor_ids, actor: current_user)
        render json: View.campaign(campaign.reload, messages: true)
      end

      def dispatch_messages
        campaign = scoped_campaign
        results = Campaigns::Dispatch.call(campaign: campaign, actor: current_user)
        render json: View.campaign(campaign.reload, messages: true).merge(attempt_results: results)
      end

      private

      def own_kind = current_user.medical_officer? ? "callup" : "camp_notice"

      def scoped_campaign
        c = Campaign.where(kind: own_kind).find(params[:id])
        scoped!(c, c.blood_bank_id)
      end
    end
  end
end
