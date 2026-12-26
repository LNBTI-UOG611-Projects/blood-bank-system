module Camps
  # FR-09: the Medical Officer In-Charge rejects a camp. It goes back to DRAFT with the reason,
  # so the Camp manager can fix it and submit again.
  #
  #   Camps::Reject.call!(actor: officer, camp: camp, reason: "Venue has no cold storage")
  module Reject
    module_function

    def call!(actor:, camp:, reason:, ip: nil)
      raise ServiceError.new("Only a medical officer can reject camps", field: :base) unless actor.role == "medical_officer"
      raise ServiceError.new("Give a reason (at least 5 characters) so the camp manager knows what to fix", field: :reason) if reason.to_s.strip.length < 5

      BloodCamp.transaction do
        camp.lock!
        raise ServiceError.new("This camp belongs to another blood bank", field: :base) if camp.blood_bank_id != actor.institution_id
        raise ServiceError.new("Only a camp waiting for approval can be rejected (this one is #{camp.status.humanize.downcase})", field: :status) unless camp.status == "pending_approval"

        camp.update!(status: "draft", rejection_reason: reason.strip)
        Audit.record!(actor: actor, action: "camp.rejected", entity: camp, reason: reason.strip, ip: ip,
                      details: { from: "pending_approval", to: "draft", name: camp.name })
      end
      camp
    end
  end
end
