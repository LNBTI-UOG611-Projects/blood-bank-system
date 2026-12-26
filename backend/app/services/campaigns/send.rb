module Campaigns
  # FR-38 / FR-39 / AC-19: approve and send a call-up through the SIMULATED gateway.
  #
  #   Campaigns::Send.call!(actor: officer, campaign: c)                     # first send: queued messages
  #   Campaigns::Send.call!(actor: officer, campaign: c, retry_failed: true) # retry: failed messages only
  #   # => { "delivered" => 2, "failed" => 1, "suppressed" => 0 }
  #
  # Rules:
  #   * Consent is checked AGAIN for every donor, on every attempt (FR-05). If the donor opted out,
  #     was paused or deferred since the list was made, the message becomes "suppressed", not sent.
  #   * One logical message per campaign + donor: a retry updates the SAME sms_log (attempts + 1),
  #     it never adds a second one. Delivered, suppressed and replied messages are never sent again.
  #   * draft → approved (the officer who presses Send is the approver) → sending → completed
  module Send
    module_function

    def call!(actor:, campaign:, retry_failed: false, today: Date.current, ip: nil)
      raise ServiceError.new("Only a medical officer can send call-ups", field: :base) unless actor.role == "medical_officer"

      SmsCampaign.transaction do
        campaign.lock! # pressing Send twice: the second press waits, then finds nothing left to send
        raise ServiceError.new("This campaign belongs to another blood bank", field: :base) if campaign.blood_bank_id != actor.institution_id
        raise ServiceError.new("A cancelled campaign cannot be sent", field: :status) if campaign.status == "cancelled"

        logs = campaign.sms_logs.where(status: retry_failed ? "failed" : "queued").includes(:donor).order(:id)
        if logs.empty?
          raise ServiceError.new(retry_failed ? "There are no failed messages to retry" : "This campaign has already been sent", field: :status)
        end

        campaign.update!(status: "approved", approved_by: actor.id, approved_at: Time.current) if campaign.status == "draft"
        campaign.update!(status: "sending")

        deferred = DonorDeferral.where(donor_id: logs.map(&:donor_id)).active_on(today).pluck(:donor_id).to_set
        counts = Hash.new(0)
        logs.each do |log|
          status = attempt(log, campaign.message_template, deferred.include?(log.donor_id))
          counts[status] += 1
        end

        campaign.update!(status: "completed")
        Audit.record!(actor: actor, action: retry_failed ? "campaign.retried" : "campaign.sent", entity: campaign, ip: ip,
                      details: counts.merge("gateway" => Sms::SimulatedGateway::NAME))
        counts
      end
    end

    # One attempt for one donor. Returns the new status.
    def attempt(log, body, deferred_now)
      now = Time.current
      if suppressed?(log.donor, deferred_now)
        log.update!(status: "suppressed", last_attempt_at: now) # not sent, so not counted as an attempt
        return "suppressed"
      end

      result = Sms::SimulatedGateway.deliver(phone: log.donor.phone, body: body, attempt: log.attempts + 1)
      log.update!(status: result.status, attempts: log.attempts + 1, last_attempt_at: now)
      result.status
    end

    # The same contact rules as the candidate list, read fresh at send time
    def suppressed?(donor, deferred_now)
      donor.status != "active" || !donor.sms_consent || donor.do_not_contact || donor.callup_suppressed || deferred_now
    end
  end
end
