module Campaigns
  # FR-37: the officer's REVIEWED recipient list becomes a draft call-up campaign.
  #
  #   Campaigns::Create.call!(actor: officer, blood_group: "O-", district: "Colombo",
  #                           donor_ids: [21, 24], message: "Urgent: O- blood is needed …")
  #   # => Result(campaign:, skipped: 0)
  #
  # Safety: the donor ids come from the browser, so they are checked again here.
  # Only donors who are STILL candidates (same filters, same rule set) are kept; the rest are "skipped".
  # Each kept donor gets ONE queued sms_log (unique campaign + donor, FR-39). Nothing is sent yet.
  module Create
    Result = Struct.new(:campaign, :skipped, keyword_init: true)
    MAX_RECIPIENTS = 500

    module_function

    def call!(actor:, blood_group:, donor_ids:, message:, district: nil, last_before: nil, ip: nil)
      raise ServiceError.new("Only a medical officer can create call-up campaigns", field: :base) unless actor.role == "medical_officer"
      raise ServiceError.new("Choose a blood group", field: :blood_group) unless BloodTypes::GROUPS.include?(blood_group)

      ids = Array(donor_ids).map(&:to_i).select(&:positive?).uniq
      raise ServiceError.new("Select at least one donor", field: :donor_ids) if ids.empty?
      raise ServiceError.new("Select at most #{MAX_RECIPIENTS} donors in one campaign", field: :donor_ids) if ids.size > MAX_RECIPIENTS

      found = Candidates.call(blood_group: blood_group, district: district.presence, last_before: last_before)
      picked = found.donors.where(id: ids).order(:id).pluck(:id)
      raise ServiceError.new("None of the selected donors can be contacted any more. Refresh the list.", field: :donor_ids) if picked.empty?

      SmsCampaign.transaction do
        campaign = SmsCampaign.create!(blood_bank_id: actor.institution_id, campaign_type: "call_up",
                                       blood_group: blood_group, district: district.presence,
                                       rule_set_id: found.rule_set.id, message_template: message.to_s.strip,
                                       target_count: picked.size, status: "draft", created_by: actor.id)
        now = Time.current
        SmsLog.insert_all!(picked.map do |donor_id|
          { sms_campaign_id: campaign.id, donor_id: donor_id, status: "queued", attempts: 0, created_at: now, updated_at: now }
        end)
        Audit.record!(actor: actor, action: "campaign.created", entity: campaign, ip: ip,
                      details: { blood_group: blood_group, district: district.presence, recipients: picked.size,
                                 skipped: ids.size - picked.size, rule_set_version: found.rule_set.version })
        Result.new(campaign: campaign, skipped: ids.size - picked.size)
      end
    end
  end
end
