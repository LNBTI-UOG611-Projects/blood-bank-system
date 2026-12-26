module Api
  module V1
    module Sponsor
      class ProfileController < BaseController
        def show
          render json: profile_json
        end

        def update
          SponsorAccounts::UpdateProfile.call!(
            actor: current_user,
            attributes: profile_params,
            ip: request.remote_ip
          )
          render json: profile_json
        end

        private

        def profile_params
          params.require(:sponsor).permit(
            :email,
            :full_name,
            :sponsor_type,
            :organisation_name,
            :contact_person,
            :phone
          )
        end

        def profile_json
          { user: current_user.as_api_json, sponsor: current_sponsor.as_api_json }
        end
      end
    end
  end
end
