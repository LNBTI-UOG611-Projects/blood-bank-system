module Requests
  # FR-29 / FR-33: ONLY a Blood Bank Manager may change a request's urgency, with a reason.
  # The request moves to the END of its new tier (tier_entered_at = now) — PRD §5.3.
  #
  #   Requests::ChangePriority.call!(actor: manager, request: request, urgency: "high", reason: "Ward called")
  module ChangePriority
    module_function

    def call!(actor:, request:, urgency:, reason:, ip: nil)
      raise ServiceError.new("Only a blood bank manager can change priority", field: :urgency) unless actor.role == "bank_manager"
      raise ServiceError.new("Give a reason (at least 5 characters)", field: :reason) if reason.to_s.strip.length < 5
      raise ServiceError.new("Urgency must be high or standard", field: :urgency) unless BloodRequest::URGENCIES.include?(urgency)

      BloodRequest.transaction do
        request.lock! # another manager may be changing it at the same moment
        raise ServiceError.new("This request belongs to another blood bank", field: :base) if request.blood_bank_id != actor.institution_id
        raise ServiceError.new("Priority can only change while the request is in the queue", field: :urgency) unless request.in_queue?
        raise ServiceError.new("The request is already #{urgency}", field: :urgency) if request.urgency == urgency

        from = request.urgency
        request.update!(urgency: urgency, tier_entered_at: Time.current)
        Audit.record!(actor: actor, action: "request.priority_changed", entity: request, reason: reason.strip, ip: ip,
                      details: { urgency: { from: from, to: urgency } })
      end
      request
    end
  end
end
