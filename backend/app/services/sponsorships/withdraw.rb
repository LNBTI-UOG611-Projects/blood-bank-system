module Sponsorships
  class Withdraw
    def self.call!(actor:, offer:, reason: nil, ip: nil)
      CampSponsorship.transaction do
        offer.lock!
        unless offer.proposed?
          raise ServiceError.new(
            "Only proposed offers can be withdrawn by a sponsor",
            field: :status,
            status: :conflict
          )
        end

        offer.update!(status: "withdrawn")
        Audit.record!(
          actor: actor,
          action: "sponsorship.withdrawn",
          entity: offer,
          reason: reason,
          ip: ip,
          details: { status: offer.status, camp_id: offer.camp_id }
        )
        offer
      end
    end
  end
end
