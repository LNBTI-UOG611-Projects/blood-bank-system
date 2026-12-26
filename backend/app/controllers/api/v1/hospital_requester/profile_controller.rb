module Api
  module V1
    module HospitalRequester
      class ProfileController < BaseController
        def show
          links = HospitalBankLink.active
                                  .includes(:blood_bank)
                                  .where(hospital_id: hospital.id)
                                  .order(:id)
          banks = links.map(&:blood_bank)

          render json: {
            requester: current_user.as_api_json.merge(active: current_user.active?),
            hospital: hospital.as_api_json,
            assigned_bank: banks.first&.as_api_json,
            assigned_banks: banks.map(&:as_api_json)
          }
        end
      end
    end
  end
end
