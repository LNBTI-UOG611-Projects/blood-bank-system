# FR-08, FR-09: what a Camp manager can do to a donation camp.
# Same pattern as Institutions: change + audit row in ONE transaction (AD-7, AC-20).
module Camps
  EDITABLE = %i[name venue district starts_at ends_at expected_donors capacity organiser_name organiser_phone].freeze

  # A new camp always starts as a draft, owned by this camp manager's blood bank.
  def self.create_draft!(actor:, attrs:, ip: nil)
    raise ServiceError.new("Your account is not linked to a blood bank") if actor.institution_id.blank?

    camp = BloodCamp.new(attrs.to_h.symbolize_keys.slice(*EDITABLE))
    camp.blood_bank_id = actor.institution_id
    camp.managed_by = actor.id
    camp.status = "draft"

    BloodCamp.transaction do
      camp.save!
      Audit.record!(actor: actor, action: "camp.created", entity: camp, ip: ip,
                    details: { name: camp.name, district: camp.district })
    end

    camp
  end

  # Only a draft can be edited (a camp under review or published is locked).
  def self.update_draft!(actor:, camp:, attrs:, ip: nil)
    raise ServiceError.new("Only a draft camp can be edited") unless camp.draft?

    BloodCamp.transaction do
      camp.update!(attrs.to_h.symbolize_keys.slice(*EDITABLE))
      changes = Audit.changes_for(camp, *EDITABLE)
      Audit.record!(actor: actor, action: "camp.updated", entity: camp, details: changes, ip: ip) if changes.any?
    end

    camp
  end

  # FR-09: draft -> pending_approval (sent to the Medical Officer).
  def self.submit!(actor:, camp:, ip: nil)
    raise ServiceError.new("Only a draft camp can be submitted for approval") unless camp.draft?

    BloodCamp.transaction do
      camp.update!(status: "pending_approval", rejection_reason: nil)
      Audit.record!(actor: actor, action: "camp.submitted", entity: camp, ip: ip,
                    details: { from: "draft", to: "pending_approval" })
    end

    camp
  end
end