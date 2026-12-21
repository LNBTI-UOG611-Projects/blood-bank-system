module Api
  module V1
    class SessionsController < ApplicationController
      skip_before_action :authenticate_user!, only: :create

      def create
        user = User.authenticate_by(
          email: params[:email].to_s,
          password: params[:password].to_s
        )

        unless user&.active? && (!user.institution || user.institution.active?)
          Audit.record!(
            actor: nil,
            action: "auth.login_failed",
            outcome: "failure",
            ip: request.remote_ip,
            details: { email: params[:email].to_s.strip.downcase.first(254) }
          )
          return render json: { error: "Invalid email or password" }, status: :unauthorized
        end

        Audit.record!(actor: user, action: "auth.login", entity: user, ip: request.remote_ip)
        render json: { token: AuthToken.issue(user), user: user.as_api_json }, status: :created
      end

      def show
        render json: { user: current_user.as_api_json }
      end

      def destroy
        User.transaction do
          current_user.increment!(:session_version)
          Audit.record!(actor: current_user, action: "auth.logout", entity: current_user, ip: request.remote_ip)
        end
        head :no_content
      end
    end
  end
end
