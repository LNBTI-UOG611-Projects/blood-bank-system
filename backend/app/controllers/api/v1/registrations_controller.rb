# FR-07/FR-11: donor and sponsor self-registration. Staff are Admin-provisioned.
module Api
  module V1
    class RegistrationsController < ApplicationController
      skip_before_action :authenticate!

      def donor
        p = params.require(:donor).permit(:full_name, :email, :password, :phone, :blood_group, :district, :home_bank_id, :sms_consent)
        user = nil
        ApplicationRecord.transaction do
          user = User.create!(email: p[:email], password: p[:password], full_name: p[:full_name], role: "donor")
          consent = ActiveModel::Type::Boolean.new.cast(p[:sms_consent])
          Donor.create!(user: user, display_name: p[:full_name], email: p[:email], phone: p[:phone],
                        blood_group: p[:blood_group].presence, district: p[:district],
                        home_bank_id: p[:home_bank_id].presence || Institution.blood_banks.active.first&.id,
                        communication_preference: consent ? "sms" : "none",
                        consent_source: "self-registration", consent_recorded_at: Time.current)
          Audit.record!(action: "donor.registered", record: user, actor: user)
        end
        render json: { token: SessionToken.issue(user), user: View.user(user) }, status: :created
      end

      def sponsor
        p = params.require(:sponsor).permit(:full_name, :email, :password, :kind, :organisation_name, :contact_phone)
        user = nil
        ApplicationRecord.transaction do
          user = User.create!(email: p[:email], password: p[:password], full_name: p[:full_name], role: "sponsor")
          Sponsor.create!(user: user, kind: p[:kind].presence || "organisation",
                          display_name: p[:organisation_name].presence || p[:full_name],
                          contact_email: p[:email], contact_phone: p[:contact_phone])
          Audit.record!(action: "sponsor.registered", record: user, actor: user)
        end
        render json: { token: SessionToken.issue(user), user: View.user(user) }, status: :created
      end

      # Public list for the donor registration form.
      def blood_banks
        render json: Institution.blood_banks.active.order(:name).map { |i| i.slice(:id, :name) }
      end
    end
  end
end
