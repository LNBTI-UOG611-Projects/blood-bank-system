module Api
  module V1
    class RegistrationsController < ApplicationController
      skip_before_action :authenticate_user!
      REGISTER_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new

      # Stop scripts creating hundreds of accounts
      rate_limit to: 5, within: 10.minutes, only: :create, store: REGISTER_LIMIT_STORE,
                 with: -> { render json: { error: "Too many sign-ups from this computer. Try again later." }, status: :too_many_requests }

      # POST /api/v1/auth/register — donors and sponsors only (FR-02, FR-07, FR-11)
      def create
        attrs = registration_params

        unless User::SELF_REGISTER_ROLES.include?(attrs[:role])
          return render json: { errors: { role: ["Role must be donor or sponsor"] } },
                        status: :unprocessable_content
        end

        user = User.new(attrs) # institution, active, session_version never come from the request

        saved = User.transaction do
          user.save && Audit.record!(actor: user, action: "user.registered", entity: user, ip: request.remote_ip,
                                     details: { role: user.role })
        end

        if saved
          render json: { token: AuthToken.issue(user), user: user.as_api_json }, status: :created
        else
          render json: { errors: user.errors.to_hash(true) }, status: :unprocessable_content
        end
      end

      private

      # Strong parameters: ONLY these fields are accepted from the outside world
      def registration_params
        params.expect(user: [:full_name, :email, :password, :password_confirmation, :role])
      end
    end
  end
end
