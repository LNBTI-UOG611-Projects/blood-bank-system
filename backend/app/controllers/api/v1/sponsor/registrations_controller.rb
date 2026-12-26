module Api
  module V1
    module Sponsor
      class RegistrationsController < ApplicationController
        skip_before_action :authenticate_user!, only: :create

        def create
          sponsor = SponsorAccounts::Register.call!(
            attributes: registration_params,
            ip: request.remote_ip
          )
          render json: {
            token: AuthToken.issue(sponsor.user),
            user: sponsor.user.as_api_json,
            sponsor: sponsor.as_api_json
          }, status: :created
        end

        private

        def registration_params
          params.require(:sponsor).permit(
            :email,
            :password,
            :password_confirmation,
            :full_name,
            :sponsor_type,
            :organisation_name,
            :contact_person,
            :phone
          )
        end
      end
    end
  end
end
