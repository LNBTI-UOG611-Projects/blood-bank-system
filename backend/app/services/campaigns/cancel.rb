module Campaigns
  # Cancel a call-up that was never sent (draft only). Its queued messages stay as a record, unsent.
  #
  #   Campaigns::Cancel.call!(actor: officer, campaign: c, reason: "Stock arrived from Kandy")
  module Cancel
    module_function

    def call!(actor:, campaign:, reason:, ip: nil)
      raise ServiceError.new("Only a medical officer can cancel call-ups", field: :base) unless actor.role == "medical_officer"
      raise ServiceError.new("Give a reason for cancelling", field: :reason) if reason.to_s.strip.empty?

      SmsCampaign.transaction do
        campaign.lock!
        raise ServiceError.new("This campaign belongs to another blood bank", field: :base) if campaign.blood_bank_id != actor.institution_id
        raise ServiceError.new("Only a draft (not yet sent) campaign can be cancelled", field: :status) unless campaign.status == "draft"

        campaign.update!(status: "cancelled")
        Audit.record!(actor: actor, action: "campaign.cancelled", entity: campaign, ip: ip, reason: reason.strip,
                      details: { from: "draft", to: "cancelled" })
      end
      campaign
    end
  end
end
