module Campaigns
  # FR-38: save the donor's answer to a delivered call-up ("accepted" = will come in, "declined").
  # The simulated gateway cannot receive replies, so the officer records what the donor said
  # (reply text, phone call or visit). Only a delivered (or already replied) message can get a reply.
  #
  #   Campaigns::RecordReply.call!(actor: officer, log: sms_log, response: "accepted")
  module RecordReply
    module_function

    def call!(actor:, log:, response:, ip: nil)
      raise ServiceError.new("Only a medical officer can record replies", field: :base) unless actor.role == "medical_officer"
      raise ServiceError.new("Reply must be accepted or declined", field: :response) unless SmsLog::RESPONSES.include?(response)

      SmsLog.transaction do
        log.lock!
        raise ServiceError.new("This message belongs to another blood bank", field: :base) if log.sms_campaign.blood_bank_id != actor.institution_id
        raise ServiceError.new("Only a delivered message can get a reply (this one is #{log.status})", field: :status) unless %w[delivered replied].include?(log.status)

        before = log.response
        log.update!(status: "replied", response: response, responded_at: Time.current)
        Audit.record!(actor: actor, action: "campaign.reply_recorded", entity: log.sms_campaign, ip: ip,
                      details: { sms_log_id: log.id, from: before, to: response }) # no name or phone in the audit
      end
      log
    end
  end
end
