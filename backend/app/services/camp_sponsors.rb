# FR-12: the Camp manager accepts or declines sponsor offers for camps of their own blood bank.
# Same pattern as Camps: change + audit row in ONE transaction (AD-7, AC-20).
module CampSponsors
  def self.list(actor)
    CampSponsorship.joins(:camp).where(blood_camps: { blood_bank_id: actor.institution_id })
                   .includes(:camp, :sponsor).newest_first
  end

  def self.find_offer(actor, id)
    list(actor).find(id) # another bank's offer = 404 (FR-03)
  end

  def self.decide!(actor:, offer:, decision:, ip: nil)
    unless %w[accepted declined].include?(decision)
      raise ServiceError.new("Decision must be accepted or declined", field: :decision)
    end
    raise ServiceError.new("This offer was already decided") unless offer.proposed?

    CampSponsorship.transaction do
      offer.update!(status: decision, decided_by: actor.id, decided_at: Time.current)
      Audit.record!(actor: actor, action: "sponsorship.#{decision}", entity: offer, ip: ip,
                    details: { camp_id: offer.camp_id, from: "proposed", to: decision })
    end

    offer
  end
end