# AD-5: signed, short-lived login tokens.
# The session_version inside lets logout and disable! cancel every existing token.
module AuthToken
  ALGORITHM = "HS256"
  LIFETIME  = 8.hours # PRD §7.1: session expiry

  def self.issue(user)
    payload = { sub: user.id, ver: user.session_version, exp: LIFETIME.from_now.to_i }
    JWT.encode(payload, secret, ALGORITHM)
  end

  # Returns the user, or nil if the token is missing, forged, expired,
  # from before a logout, or the account is disabled.
  def self.user_from(token)
    return nil if token.blank?

    payload, _header = JWT.decode(token, secret, true, { algorithm: ALGORITHM })
    user = User.find_by(id: payload["sub"])
    return nil unless user&.active? && user.session_version == payload["ver"]

    user
  rescue JWT::DecodeError # also covers expired and tampered tokens
    nil
  end

  def self.secret
    Rails.application.secret_key_base
  end
end
