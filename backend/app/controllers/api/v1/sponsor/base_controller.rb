module Api
  module V1
    module Sponsor
      class BaseController < ApplicationController
        before_action :require_active_sponsor!

        private

        def require_active_sponsor!
          require_role!(:sponsor)
          return if performed?
          return if current_user.sponsor&.active?

          render json: { error: "Sponsor profile is inactive or unavailable" },
                 status: :forbidden
        end

        def current_sponsor
          current_user.sponsor
        end
      end
    end
  end
end
