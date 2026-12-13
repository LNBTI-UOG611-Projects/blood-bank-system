module Api
  module V1
    module Donor
      # FR-05, FR-37: the donor turns SMS consent on or off.
      class SmsPreferencesController < ApplicationController
        before_action -> { require_role!(:donor) }
        before_action :set_donor

        # GET /api/v1/donor/sms_preferences
        def show
          render json: { sms_preferences: preferences }
        end

        # PATCH /api/v1/donor/sms_preferences  { "sms_consent": true | false }
        def update
          raise ServiceError.new("Please send sms_consent as true or false", field: :sms_consent) unless [true, false].include?(params[:sms_consent])

          Donors.update_sms_preferences!(actor: current_user, donor: @donor, sms_consent: params[:sms_consent], ip: request.remote_ip)
          render json: { sms_preferences: preferences }
        end

        private

        # No profile yet = nothing to change (complete the profile first)
        def set_donor
          @donor = Donors.for_user(current_user)
          raise ServiceError.new("Complete your donor profile first") unless @donor
        end

        def preferences
          { phone: @donor.phone, sms_consent: @donor.sms_consent, consent_source: @donor.consent_source,
            consent_at: @donor.consent_at, do_not_contact: @donor.do_not_contact, opted_out_at: @donor.opted_out_at }
        end
      end
    end
  end
end