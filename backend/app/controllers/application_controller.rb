class ApplicationController < ActionController::API
  # FR-03: every endpoint requires a logged-in user unless it explicitly opts out
  before_action :authenticate_user!

  private

  def current_user
    @current_user ||= AuthToken.user_from(bearer_token)
  end

  # 401 — we don't know who you are
  def authenticate_user!
    render json: { error: "Not signed in" }, status: :unauthorized unless current_user
  end

  # 403 — we know who you are, but your role may not do this (AD-6)
  # Use in a controller: before_action -> { require_role!(:admin) }
  def require_role!(*roles)
    return if roles.map(&:to_s).include?(current_user&.role)

    render json: { error: "Not allowed for your role" }, status: :forbidden
  end

  def bearer_token
    header = request.headers["Authorization"].to_s
    header.delete_prefix("Bearer ") if header.start_with?("Bearer ")
  end
end
