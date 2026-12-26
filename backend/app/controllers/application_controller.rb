class ApplicationController < ActionController::API
  # FR-03: every endpoint requires a logged-in user unless it explicitly opts out
  before_action :authenticate_user!

  # Turn common errors into clear JSON answers instead of a crash page
  rescue_from ActiveRecord::RecordNotFound do
    render json: { error: "Not found" }, status: :not_found
  end

  rescue_from ActiveRecord::RecordInvalid do |e|
    render json: { errors: e.record.errors.to_hash(true) }, status: :unprocessable_content
  end

  rescue_from ServiceError do |e|
    render json: { error: e.message, errors: { e.field => [e.message] } }, status: :unprocessable_content
  end

  private

  MAX_PER_PAGE = 100

  # ?per_page=10 asks for a shorter page (1–100). Anything else keeps the list's own default.
  def per_page(default)
    asked = params[:per_page].to_i
    asked.between?(1, MAX_PER_PAGE) ? asked : default
  end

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

    # FR-42: a blocked attempt is a security event, so it is recorded
    Audit.record!(actor: current_user, action: "access.denied", outcome: "denied", ip: request.remote_ip,
                  details: { method: request.method, path: request.path })
    render json: { error: "Not allowed for your role" }, status: :forbidden
  end

  def bearer_token
    header = request.headers["Authorization"].to_s
    header.delete_prefix("Bearer ") if header.start_with?("Bearer ")
  end
  rescue_from ServiceError do |e|
    render json: { error: e.message, errors: { e.field => [e.message] } }, status: e.status
  end
end
