# FR-37: the Medical Officer confirms a recipient set. Suppressed donors are
# recorded as Suppressed rather than queued.
module Campaigns
  class ConfirmRecipients
    def self.call(campaign:, donor_ids:, actor:)
      raise Bbms::Error.new("Campaign is #{campaign.status}; recipients are already confirmed.") unless campaign.status == "Draft"
      raise Bbms::Error.new("Select at least one recipient.") if Array(donor_ids).empty?

      ApplicationRecord.transaction do
        donors = Donor.where(id: donor_ids, home_bank_id: campaign.blood_bank_id)
        raise Bbms::Forbidden if donors.size != Array(donor_ids).uniq.size

        donors.each do |donor|
          reason = donor.suppression_reason
          campaign.campaign_messages.create!(donor: donor, state: reason ? "Suppressed" : "Queued", suppression_reason: reason)
        end
        campaign.update!(status: "Confirmed", confirmed_by: actor, confirmed_at: Time.current,
                         rule_set: campaign.rule_set || RuleSet.active)
        Audit.record!(action: "campaign.recipients_confirmed", record: campaign, actor: actor,
                      changes: { recipients: donors.size })
        campaign
      end
    end
  end
end
