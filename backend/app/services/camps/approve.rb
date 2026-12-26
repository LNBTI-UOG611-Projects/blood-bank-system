module Camps
  # FR-09 / AC-06: the Medical Officer In-Charge approves a camp for publication.
  #   pending_approval → published   (only camps of the officer's own blood bank)
  # Kept in its own file so it never conflicts with the Camp manager's app/services/camps.rb.
  #
  #   Camps::Approve.call!(actor: officer, camp: camp, note: "Please share the venue map")
  # note = optional comment to the camp manager, saved as the audit reason
  module Approve
    module_function

    def call!(actor:, camp:, note: nil, ip: nil)
      raise ServiceError.new("Only a medical officer can approve camps", field: :base) unless actor.role == "medical_officer"

      BloodCamp.transaction do
        camp.lock! # two officers clicking at the same moment: only one approval
        raise ServiceError.new("This camp belongs to another blood bank", field: :base) if camp.blood_bank_id != actor.institution_id
        raise ServiceError.new("Only a camp waiting for approval can be approved (this one is #{camp.status.humanize.downcase})", field: :status) unless camp.status == "pending_approval"
        raise ServiceError.new("This camp has already started. Ask the camp manager to change the date.", field: :starts_at) if camp.starts_at <= Time.current

        camp.update!(status: "published", approved_by: actor.id, approved_at: Time.current, rejection_reason: nil)
        Audit.record!(actor: actor, action: "camp.approved", entity: camp, ip: ip, reason: note.to_s.strip.presence,
                      details: { from: "pending_approval", to: "published", name: camp.name })
      end
      camp
    end
  end
end
