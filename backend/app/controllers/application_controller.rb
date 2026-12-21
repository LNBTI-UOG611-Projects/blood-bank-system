class ApplicationController < ActionController::API
  before_action :authenticate_user!

  rescue_from ActiveRecord::RecordNotFound do
    render json: { error: "Not found" }, status: :not_found
  end

  rescue_from ActiveRecord::RecordInvalid do |error|
    render json: { errors: error.record.errors.to_hash(true) },
           status: :unprocessable_entity
  end

  rescue_from ServiceError do |error|
    render json: {
      error: error.message,
      errors: { error.field => [ error.message ] }
    }, status: error.status
  end

  private

  def current_user
    @current_user ||= AuthToken.user_from(bearer_token)
  end

  def authenticate_user!
    return if current_user

    render json: { error: "Not signed in" }, status: :unauthorized
  end

  def require_role!(*roles)
    return if roles.map(&:to_s).include?(current_user&.role)

    Audit.record!(
      actor: current_user,
      action: "access.denied",
      outcome: "denied",
      ip: request.remote_ip,
      details: { method: request.method, path: request.path }
    )
    render json: { error: "Not allowed for your role" }, status: :forbidden
  end

  def bearer_token
    header = request.headers["Authorization"].to_s
    header.delete_prefix("Bearer ") if header.start_with?("Bearer ")
  end
end
