# FR-29: only a Blood Bank Manager overrides urgency, with a reason. The request
# enters the end of the new tier (FR-28).
module Requests
  class ChangePriority
    def self.call(request:, actor:, urgency:, reason:)
      raise Bbms::Forbidden.new("Only a Blood Bank Manager can change request priority.") unless actor.bank_manager?
      raise Bbms::Error.new("A reason is required to change priority.") if reason.blank?
      raise Bbms::Error.new("Urgency must be High or Standard.") unless Bbms::Vocabulary::URGENCIES.include?(urgency)

      ApplicationRecord.transaction do
        request.lock!
        raise Bbms::Error.new("Closed requests cannot change priority.") if request.terminal?
        raise Bbms::Error.new("Request is already #{urgency}.") if request.urgency == urgency

        old = request.urgency
        request.update!(urgency: urgency, tier_entered_at: Time.current)
        Audit.record!(action: "request.priority_changed", record: request, actor: actor, reason: reason,
                      changes: { from: old, to: urgency })
        request
      end
    end
  end
end
