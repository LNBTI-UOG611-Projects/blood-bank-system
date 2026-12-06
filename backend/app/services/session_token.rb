# Signed, expiring session tokens (PRD §7.1). The token carries the user's
# session_version so logout/disable/reset revokes every outstanding token.
module SessionToken
  ALGORITHM = "HS256"

  module_function

  def issue(user)
    ttl = Rails.configuration.x.bbms.jwt_ttl_minutes.minutes
    payload = { sub: user.id, sv: user.session_version, exp: ttl.from_now.to_i, iat: Time.current.to_i }
    JWT.encode(payload, secret, ALGORITHM)
  end

  # Returns the active user or nil.
  def authenticate(token)
    payload, = JWT.decode(token, secret, true, algorithm: ALGORITHM)
    user = User.find_by(id: payload["sub"])
    return nil unless user&.active? && user.session_version == payload["sv"]
    user
  rescue JWT::DecodeError
    nil
  end

  def secret = Rails.application.secret_key_base
end
