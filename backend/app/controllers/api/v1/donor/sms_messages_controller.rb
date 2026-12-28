module Api
  module V1
    module Donor
      # FR-38: the donor reads the camp notices they received and replies.
      class SmsMessagesController < ApplicationController
        before_action -> { require_role!(:donor) }
        before_action :set_donor

        # GET /api/v1/donor/sms_messages
        def index
          render json: { messages: CampSms.donor_messages(@donor).map { |l| row(l) } }
        end

        # POST /api/v1/donor/sms_messages/:id/respond  { "response": "accepted" | "declined" }
        def respond
          log = CampSms.respond!(actor: current_user, donor: @donor, log_id: params[:id],
                                 response: params[:response], ip: request.remote_ip)
          render json: { message: row(log) }
        end

        private

        def set_donor
          @donor = Donors.for_user(current_user)
          raise ServiceError.new("Complete your donor profile first") unless @donor
        end

        def row(log)
          campaign = log.sms_campaign
          log.as_api_json.merge(message: campaign.message_template, camp_name: campaign.camp&.name,
                                sent_at: campaign.created_at)
        end
      end
    end
  end
end