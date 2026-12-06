class ApplicationController < ActionController::API
  before_action :set_request_context
  before_action :authenticate!

  rescue_from Bbms::Error, with: :render_bbms_error
  rescue_from ActiveRecord::RecordInvalid, with: :render_invalid
  rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
  rescue_from ActiveRecord::StaleObjectError, with: :render_stale
  rescue_from ActionController::ParameterMissing, with: :render_bad_params

  attr_reader :current_user

  private

  def set_request_context
    Current.request_id = request.request_id
  end

  def authenticate!
    token = request.authorization.to_s.delete_prefix("Bearer ").presence
    @current_user = token && SessionToken.authenticate(token)
    raise Bbms::Unauthenticated unless @current_user

    Current.user = @current_user
  end

  # Server-side role check (FR-03). Hiding a screen is not authorization.
  def allow!(*roles)
    return if roles.map(&:to_s).include?(current_user.role)

    Audit.record_failure!(action: "access.denied", reason: "#{controller_path}##{action_name} as #{current_user.role}")
    raise Bbms::Forbidden
  end

  # Institution boundary (FR-03). Raises NotFound, so other institutions' IDs are
  # indistinguishable from missing ones (AC-03).
  def scoped!(record, institution_id)
    return record if institution_id.present? && institution_id == current_user.institution_id

    Audit.record_failure!(action: "scope.denied", record: record, reason: "#{controller_path}##{action_name}")
    raise ActiveRecord::RecordNotFound
  end

  def render_bbms_error(error)
    render json: { error: { code: error.code, message: error.message, details: error.details }.compact }, status: error.status
  end

  def render_invalid(error)
    render json: { error: { code: "VALIDATION_FAILED", message: "Check the highlighted fields.",
                            fields: error.record.errors.to_hash(true) } }, status: :unprocessable_content
  end

  def render_not_found(_error = nil)
    render json: { error: { code: "NOT_FOUND", message: "Record not found." } }, status: :not_found
  end

  def render_stale(_error = nil)
    render json: { error: { code: "CONFLICT", message: "The record changed. Refresh and try again." } }, status: :conflict
  end

  def render_bad_params(error)
    render json: { error: { code: "VALIDATION_FAILED", message: error.message } }, status: :bad_request
  end
end
