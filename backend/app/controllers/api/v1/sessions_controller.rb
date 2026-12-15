module Api
  module V1
    class SessionsController < ApplicationController
      LOGIN_LIMIT_STORE = ActiveSupport::Cache::MemoryStore.new

      # PRD §7.1: login throttling — 5 attempts per minute per computer
      rate_limit to: 5, within: 1.minute, only: :create, store: LOGIN_LIMIT_STORE,
                 with: -> { render json: { error: "Too many login attempts. Try again in a minute." }, status: :too_many_requests }

      skip_before_action :authenticate_user!, only: :create # login is public; logout is not
      # POST /api/v1/auth/login
      def create
        user = User.authenticate_by(email: params[:email].to_s, password: params[:password].to_s)

        if user&.active?
          Audit.record!(actor: user, action: "auth.login", entity: user, ip: request.remote_ip)
          render json: { token: AuthToken.issue(user), user: user.as_api_json(avatar: true) }, status: :created
        else
          # Same answer for unknown email, wrong password and disabled account,
          # so an attacker cannot learn which emails exist
          Audit.record!(actor: nil, action: "auth.login_failed", outcome: "failure", ip: request.remote_ip,
                        details: { email: params[:email].to_s.strip.downcase.first(254) })
          render json: { error: "Invalid email or password" }, status: :unauthorized
        end
      end

      # DELETE /api/v1/auth/logout
      def destroy
        User.transaction do
          current_user.increment!(:session_version) # every existing token stops working
          Audit.record!(actor: current_user, action: "auth.logout", entity: current_user, ip: request.remote_ip)
        end
        head :no_content
      end

      # GET /api/v1/auth/me — React calls this on page load to restore the session
      def show
        render json: { user: current_user.as_api_json(avatar: true) }
      end
    end
  end
end
