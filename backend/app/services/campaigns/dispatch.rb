# FR-38/FR-39: idempotent, consent-aware simulated dispatch. Each campaign/donor
# pair is one logical message; retries reuse it and recheck consent each attempt.
module Campaigns
  class Dispatch
    RETRYABLE = %w[Queued Failed].freeze

    def self.call(campaign:, actor:)
      raise Bbms::Error.new("Confirm recipients before sending.") if campaign.status == "Draft"

      results = Hash.new(0)
      campaign.campaign_messages.where(state: RETRYABLE).find_each do |message|
        results[attempt!(message, actor)] += 1
      end
      campaign.update!(status: "Sent") if campaign.status == "Confirmed"
      results
    end

    def self.attempt!(message, actor)
      ApplicationRecord.transaction do
        message.lock!
        return message.state unless RETRYABLE.include?(message.state)

        donor = message.donor.reload # current preference, not a cached copy
        now = Time.current
        if (reason = donor.suppression_reason)
          message.update!(state: "Suppressed", suppression_reason: reason, last_attempt_at: now)
        else
          outcome = SimulatedGateway.deliver(phone: donor.phone, body: message.campaign.template)
          message.update!(state: outcome == :failed ? "Failed" : "SimulatedDelivered",
                          attempts: message.attempts + 1, last_attempt_at: now)
        end
        Audit.record!(action: "message.#{message.state.underscore}", record: message, actor: actor,
                      reason: message.suppression_reason)
        message.state
      end
    end
  end
end
