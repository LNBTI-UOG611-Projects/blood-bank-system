# PRD §7.1 — login throttling.
class Rack::Attack
  throttle("logins/ip", limit: 10, period: 60) do |req|
    req.ip if req.path == "/api/v1/auth/login" && req.post?
  end

  throttle("logins/email", limit: 5, period: 60) do |req|
    if req.path == "/api/v1/auth/login" && req.post?
      req.params["email"].to_s.downcase.presence
    end
  end

  self.throttled_responder = lambda do |_req|
    body = { error: { code: "THROTTLED", message: "Too many sign-in attempts. Wait a minute and try again." } }
    [429, { "Content-Type" => "application/json" }, [body.to_json]]
  end
end
