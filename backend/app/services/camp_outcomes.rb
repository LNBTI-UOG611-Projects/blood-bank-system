# FR-09: the Camp manager records what happened at a published camp.
# Same pattern as Camps: change + audit row in ONE transaction (AD-7, AC-20).
module CampOutcomes
  # Camps of this blood bank that are ready for an outcome (published) or already done (completed).
  def self.list(actor)
    BloodCamp.for_bank(actor.institution_id).where(status: %w[published completed]).order(starts_at: :desc, id: :desc)
  end

  # Counts from donation records (read-only).
  def self.counts(camp)
    donations = Donation.where(camp_id: camp.id)
    { collected: donations.where(status: "completed").count,
      deferred: donations.where(precheck_outcome: "deferred").count }
  end

  def self.record!(actor:, camp:, attended_count:, ip: nil)
    raise ServiceError.new("Only an approved (published) camp can be completed") unless camp.status == "published"

    count = Integer(attended_count.to_s, exception: false)
    raise ServiceError.new("Attended count must be 0 or more", field: :attended_count) if count.nil? || count.negative?

    BloodCamp.transaction do
      camp.update!(attended_count: count, status: "completed")
      Audit.record!(actor: actor, action: "camp.completed", entity: camp, ip: ip,
                    details: { attended_count: count })
    end

    camp
  end
end