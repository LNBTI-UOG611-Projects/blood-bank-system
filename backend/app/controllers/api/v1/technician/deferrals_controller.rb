module Api
  module V1
    module Technician
      class DeferralsController < BaseController
        def index
          deferrals = DonorDeferral.includes(:donor, :recorder).order(start_date: :desc, id: :desc)
          render json: { donor_deferrals: deferrals.limit(100).map(&:as_technician_json) }
        end

        def create
          deferral = Deferrals::Create.call!(actor: current_user, attributes: deferral_params, ip: request.remote_ip)
          render json: { donor_deferral: deferral.as_technician_json }, status: :created
        end

        private

        def deferral_params
          params.require(:donor_deferral).permit(:donor_id, :category_code, :start_date, :end_date)
        end
      end
    end
  end
end
