# FR-36..FR-39: simulated camp SMS notices (no real SMS is ever sent) and donor replies.
# Same pattern as Camps: change + audit row in ONE transaction (AD-7, AC-20).
module CampSms
  # Messages must never carry medical or patient details (FR-37).
  FORBIDDEN = /screening|diagnos|patient|result|hiv|hepatitis|disease/i

  # Donors who should receive a notice for this camp (same district, active).
  def self.audience(camp)
    Donor.where(status: "active", district: camp.district)
  end

  # Consent is checked again before EVERY attempt (FR-37).
  def self.may_contact?(donor)
    donor.sms_consent && !donor.do_not_contact && !donor.callup_suppressed
  end

  def self.list(actor)
    SmsCampaign.for_bank(actor.institution_id).where(campaign_type: "camp_notice").includes(:camp).newest_first
  end

  def self.counts(campaign)
    logs = campaign.sms_logs
    { recipients: logs.count, delivered: logs.where(status: %w[delivered replied]).count,
      suppressed: logs.where(status: "suppressed").count, replied: logs.where(status: "replied").count }
  end

  # Camp manager: send a camp notice (simulated gateway).
  def self.send_notice!(actor:, camp:, message:, ip: nil)
    raise ServiceError.new("Your account is not linked to a blood bank") if actor.institution_id.blank?
    raise ServiceError.new("Only a published camp can be announced") unless camp.status == "published"

    text = message.to_s.squish
    raise ServiceError.new("Please write a message", field: :message) if text.blank?
    raise ServiceError.new("Message is too long (max 320 characters)", field: :message) if text.length > 320
    if text.match?(FORBIDDEN)
      raise ServiceError.new("Message must not contain screening, diagnosis or patient details", field: :message)
    end

    donors = audience(camp).to_a
    campaign = SmsCampaign.new(blood_bank_id: actor.institution_id, campaign_type: "camp_notice", camp_id: camp.id,
                               district: camp.district, message_template: text, target_count: donors.size,
                               status: "sending", created_by: actor.id)

    SmsCampaign.transaction do
      campaign.save!
      donors.each do |donor|
        # Simulated gateway: delivered when consent allows, otherwise suppressed (no attempt made)
        if may_contact?(donor)
          SmsLog.create!(sms_campaign: campaign, donor: donor, status: "delivered", attempts: 1,
                         last_attempt_at: Time.current)
        else
          SmsLog.create!(sms_campaign: campaign, donor: donor, status: "suppressed", attempts: 0)
        end
      end
      campaign.update!(status: "completed")
      c = counts(campaign)
      Audit.record!(actor: actor, action: "sms.camp_notice_sent", entity: campaign, ip: ip,
                    details: { camp_id: camp.id, recipients: c[:recipients], delivered: c[:delivered],
                               suppressed: c[:suppressed] })
    end

    campaign
  end

  # Donor: the messages I received (suppressed ones are not shown).
  def self.donor_messages(donor)
    SmsLog.where(donor_id: donor.id).where.not(status: %w[suppressed queued failed])
          .includes(sms_campaign: :camp).order(created_at: :desc, id: :desc)
  end

  # Donor: reply to a message (accepted / declined).
  def self.respond!(actor:, donor:, log_id:, response:, ip: nil)
    log = SmsLog.where(donor_id: donor.id).find(log_id)
    raise ServiceError.new("Reply must be accepted or declined", field: :response) unless SmsLog::RESPONSES.include?(response)
    raise ServiceError.new("This message cannot be answered") unless %w[delivered replied].include?(log.status)

    SmsLog.transaction do
      log.update!(status: "replied", response: response, responded_at: Time.current)
      Audit.record!(actor: actor, action: "sms.replied", entity: log, ip: ip, details: { response: response })
    end

    log
  end
end