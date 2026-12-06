# FR-01/FR-02: sign in, sign out, current account, password reset.
module Api
  module V1
    class AuthController < ApplicationController
      skip_before_action :authenticate!, only: %i[login request_reset reset_password]

      def login
        user = User.find_by(email: params.require(:email).to_s.strip.downcase)
        if user&.authenticate(params.require(:password).to_s)
          unless user.active?
            Audit.record_failure!(action: "auth.login", actor: user, reason: "account disabled")
            raise Bbms::Error.new("This account is disabled. Contact your administrator.", status: 403, code: "ACCOUNT_DISABLED")
          end
          Audit.record!(action: "auth.login", record: user, actor: user)
          render json: { token: SessionToken.issue(user), user: View.user(user) }
        else
          Audit.record_failure!(action: "auth.login", actor: nil, reason: "invalid credentials")
          raise Bbms::Error.new("Email or password is incorrect.", status: 401, code: "UNAUTHENTICATED")
        end
      end

      def logout
        current_user.revoke_sessions!
        Audit.record!(action: "auth.logout", record: current_user)
        head :no_content
      end

      def me
        render json: { user: View.user(current_user) }
      end

      # Always the same response, so it never reveals whether an account exists.
      # No email is sent in v1; the token is written to the development log.
      def request_reset
        user = User.active.find_by(email: params.require(:email).to_s.strip.downcase)
        if user
          token = SecureRandom.urlsafe_base64(24)
          user.update!(reset_token_digest: Digest::SHA256.hexdigest(token), reset_sent_at: Time.current)
          Audit.record!(action: "auth.reset_requested", record: user, actor: user)
          Rails.logger.info("[simulated-email] password reset token for user ##{user.id}: #{token}") if Rails.env.development?
        end
        render json: { message: "If the account exists, reset instructions have been issued (simulated)." }
      end

      def reset_password
        digest = Digest::SHA256.hexdigest(params.require(:token).to_s)
        user = User.active.find_by(reset_token_digest: digest)
        raise Bbms::Error.new("This reset link is invalid or expired.") if user.nil? || user.reset_sent_at < 1.hour.ago

        User.transaction do
          user.update!(password: params.require(:password), reset_token_digest: nil, reset_sent_at: nil,
                       session_version: user.session_version + 1)
          Audit.record!(action: "auth.password_reset", record: user, actor: user)
        end
        render json: { message: "Password updated. Sign in with your new password." }
      end
    end
  end
end
