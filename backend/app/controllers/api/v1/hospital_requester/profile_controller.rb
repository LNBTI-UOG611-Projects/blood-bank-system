module Api
  module V1
    module HospitalRequester
      class ProfileController < BaseController
        def show
          link = HospitalBankLink.active
                                 .includes(:blood_bank)
                                 .find_by(hospital_id: hospital.id)

          render json: {
            requester: current_user.as_api_json,
            hospital: hospital.as_api_json,
            assigned_bank: link&.blood_bank&.as_api_json
          }
        end
      end
    end
  end
end
