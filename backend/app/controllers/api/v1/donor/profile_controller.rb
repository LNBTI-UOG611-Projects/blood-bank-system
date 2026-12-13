module Api
  module V1
    module Donor
      # FR-05: the donor completes and updates their own donor profile.
      class ProfileController < ApplicationController
        before_action -> { require_role!(:donor) }

        # GET /api/v1/donor/profile  ({ "profile": null } until it is completed)
        def show
          donor = Donors.for_user(current_user)
          render json: { profile: donor&.as_api_json }
        end

        # POST /api/v1/donor/profile  ("Complete your donor profile")
        def create
          donor = Donors.complete_profile!(actor: current_user, attrs: profile_params,
                                           sms_consent: params[:sms_consent] == true, ip: request.remote_ip)
          render json: { profile: donor.as_api_json }, status: :created
        end

        # PATCH /api/v1/donor/profile
        def update
          donor = Donors.for_user(current_user)
          raise ActiveRecord::RecordNotFound unless donor

          donor = Donors.update_profile!(actor: current_user, donor: donor, attrs: profile_params, ip: request.remote_ip)
          render json: { profile: donor.as_api_json }
        end

        private

        def profile_params
          params.expect(profile: [:full_name, :date_of_birth, :sex, :blood_group, :phone, :district])
        end
      end
    end
  end
end