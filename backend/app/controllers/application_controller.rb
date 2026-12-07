class ApplicationController < ActionController::API
  private

  # The logged-in user for this request, or nil
  def current_user
    @current_user ||= AuthToken.user_from(bearer_token)
  end

  # Use as: before_action :authenticate_user!
  def authenticate_user!
    render json: { error: "Not signed in" }, status: :unauthorized unless current_user
  end

  # Reads "Authorization: Bearer <token>"
  def bearer_token
    header = request.headers["Authorization"].to_s
    header.delete_prefix("Bearer ") if header.start_with?("Bearer ")
  end
end
