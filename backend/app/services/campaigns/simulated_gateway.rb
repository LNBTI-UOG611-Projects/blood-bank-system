# The only "SMS gateway" in v1 (FR-38). Nothing leaves the system.
# Deterministic: donors whose synthetic phone ends in "0" simulate a failure,
# so the Failed path can be demonstrated and tested.
module Campaigns
  class SimulatedGateway
    def self.deliver(phone:, body:)
      Rails.logger.info("[simulated-sms] #{body.length} chars (not sent)")
      phone.to_s.end_with?("0") ? :failed : :simulated_delivered
    end
  end
end
