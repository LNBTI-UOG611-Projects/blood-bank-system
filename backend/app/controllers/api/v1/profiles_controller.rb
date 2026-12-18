module Api
  module V1
    # P3: "My profile" for every role. Only ever the logged-in user's own account.
    class ProfilesController < ApplicationController
      PASSWORD_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new

      # Stops someone at an unlocked computer guessing the current password
      rate_limit to: 5, within: 10.minutes, only: :password, store: PASSWORD_LIMIT_STORE,
                 by: -> { "user-#{current_user&.id}" },
                 with: -> { render json: { error: "Too many attempts. Try again in a few minutes." }, status: :too_many_requests }

      # GET /api/v1/profile
      def show
        render json: { profile: profile_json(current_user) }
      end

      # PATCH /api/v1/profile   { "profile": { "full_name": "...", "bio": "...", "avatar": "data:image/jpeg;base64,..." } }
      def update
        user = Profiles.update!(user: current_user, attrs: params.expect(profile: [:full_name, :bio, :avatar]),
                                ip: request.remote_ip)
        render json: { profile: profile_json(user) }
      end

      # PATCH /api/v1/profile/password
      #   { "password_change": { "current_password": "...", "password": "...", "password_confirmation": "..." } }
      # Returns a NEW token: this browser stays logged in, every other one is logged out.
      def password
        pw = params.expect(password_change: [:current_password, :password, :password_confirmation])
        user = Profiles.change_password!(user: current_user, current_password: pw[:current_password],
                                         password: pw[:password], password_confirmation: pw[:password_confirmation],
                                         ip: request.remote_ip)
        render json: { token: AuthToken.issue(user), message: "Password changed" }
      end

      private

      def profile_json(user)
        user.as_api_json(avatar: true).merge(bio: user.bio, member_since: user.created_at)
      end
    end
  end
end
