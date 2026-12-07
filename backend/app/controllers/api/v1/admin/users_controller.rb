module Api
  module V1
    module Admin
      class UsersController < ApplicationController
        before_action -> { require_role!(:admin) }

        # GET /api/v1/admin/users — FR-02: the Admin sees every account
        def index
          users = User.includes(:institution).order(:role, :email)
          render json: { users: users.map { |u| u.as_api_json.merge(active: u.active?) } }
        end
      end
    end
  end
end
