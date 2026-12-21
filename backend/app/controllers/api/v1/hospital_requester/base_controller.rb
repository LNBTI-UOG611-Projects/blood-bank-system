module Api
  module V1
    module HospitalRequester
      class BaseController < ApplicationController
        before_action :require_hospital_requester!

        private

        def require_hospital_requester!
          require_role!(:hospital_requester)
          return if performed?
          return if current_user.institution&.hospital? && current_user.institution.active?

          render json: { error: "Hospital requester has no active hospital context" },
                 status: :forbidden
        end

        def hospital
          current_user.institution
        end

        def assigned_link(bank_id = nil)
          links = HospitalBankLink.active.where(hospital_id: hospital.id)
          link = bank_id.present? ? links.find_by(blood_bank_id: bank_id) : links.first
          return link if link

          raise ServiceError.new(
            "No assigned blood bank is available",
            field: :blood_bank_id
          )
        end
      end
    end
  end
end
