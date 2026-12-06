# Prototype settings (PRD §12 assumptions). Synthetic defaults, not institutional policy.
Rails.application.config.x.bbms = ActiveSupport::OrderedOptions.new.tap do |c|
  c.reservation_minutes = Integer(ENV.fetch("RESERVATION_MINUTES", 30))
  c.jwt_ttl_minutes     = Integer(ENV.fetch("JWT_TTL_MINUTES", 120))
  c.display_time_zone   = "Asia/Colombo"
end
