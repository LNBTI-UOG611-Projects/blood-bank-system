module AuthToken
  ALGORITHM = "HS256"
  LIFETIME = 8.hours

  module_function

  def issue(user)
    payload = {
      sub: user.id,
      ver: user.session_version,
      exp: LIFETIME.from_now.to_i
    }
    JWT.encode(payload, secret, ALGORITHM)
  end

  def user_from(token)
    return if token.blank?

    payload, = JWT.decode(token, secret, true, algorithm: ALGORITHM)
    user = User.find_by(id: payload["sub"])
    return unless user&.active? && user.session_version == payload["ver"]
    return if user.institution && !user.institution.active?

    user
  rescue JWT::DecodeError
    nil
  end

  def secret
    Rails.application.secret_key_base
  end
end
