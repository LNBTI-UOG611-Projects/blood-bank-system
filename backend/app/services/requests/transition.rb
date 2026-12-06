# Simple audited request transitions: review, reject, cancel.
module Requests
  class Transition
    def self.call(request:, to:, actor:, reason: nil, expected_lock_version: nil)
      ApplicationRecord.transaction do
        request.lock!
        if expected_lock_version && request.lock_version != expected_lock_version.to_i
          raise Bbms::Conflict.new(details: { current_state: request.state })
        end
        raise Bbms::Error.new("A reason is required.") if to == "Rejected" && reason.blank?

        from = request.state
        request.transition_to!(to, actor: actor, reason: reason, attrs: (reason ? { decision_reason: reason } : {}))
        Audit.record!(action: "request.#{to.underscore}", record: request, actor: actor, reason: reason,
                      changes: { from: from, to: to })
        request
      end
    end
  end
end
