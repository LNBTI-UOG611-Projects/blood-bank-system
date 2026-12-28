module Api
  module V1
    module CampManager
      # FR-36..FR-39: the Camp manager sends a camp SMS notice (simulated gateway).
      class SmsNoticesController < ApplicationController
        before_action -> { require_role!(:camp_manager) }

        # GET /api/v1/camp_manager/sms_notices
        def index
          notices = CampSms.list(current_user)
          render json: { notices: notices.map { |n| row(n) } }
        end

        # POST /api/v1/camp_manager/sms_notices  { "camp_id": 1, "message": "..." }
        def create
          camp = BloodCamp.for_bank(current_user.institution_id).find(params[:camp_id])
          notice = CampSms.send_notice!(actor: current_user, camp: camp, message: params[:message],
                                        ip: request.remote_ip)
          render json: { notice: row(notice) }, status: :created
        end

        private

        def row(notice)
          notice.as_api_json.merge(CampSms.counts(notice))
        end
      end
    end
  end
end