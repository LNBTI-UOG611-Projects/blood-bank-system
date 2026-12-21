module Api
  module V1
    module Technician
      class BaseController < ApplicationController
        before_action :require_technician!

        private

        def require_technician!
          require_role!(:technician)
          return if performed?
          return if current_user.institution&.blood_bank? && current_user.institution.active?

          render json: { error: "Technician has no active blood bank context" }, status: :forbidden
        end

        def bank
          current_user.institution
        end

        def scoped_units
          BloodUnit.for_bank(bank.id)
        end

        def scoped_requests
          BloodRequest.for_bank(bank.id)
        end
      end
    end
  end
end
