# Per-request context used by audit events.
class Current < ActiveSupport::CurrentAttributes
  attribute :user, :request_id
end
