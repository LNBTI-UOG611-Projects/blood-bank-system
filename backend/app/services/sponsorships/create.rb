module Sponsorships
  class Create
    ALLOWED_ATTRIBUTES = %i[
      camp_id support_type description quantity_detail delivery_date
    ].freeze

    def self.call!(actor:, attributes:, ip: nil)
      sponsor = active_sponsor!(actor)
      values = attributes.to_h.symbolize_keys.slice(*ALLOWED_ATTRIBUTES)
      camp = BloodCamp.published.find(values.delete(:camp_id))

      CampSponsorship.transaction do
        offer = CampSponsorship.create!(
          values.merge(camp: camp, sponsor: sponsor, status: "proposed")
        )
        Audit.record!(
          actor: actor,
          action: "sponsorship.proposed",
          entity: offer,
          ip: ip,
          details: {
            status: offer.status,
            camp_id: camp.id,
            support_type: offer.support_type,
            quantity_detail: offer.quantity_detail,
            delivery_date: offer.delivery_date
          }
        )
        offer
      end
    end

    def self.active_sponsor!(actor)
      sponsor = Sponsor.find_by(user_id: actor.id)
      return sponsor if sponsor&.active?

      raise ServiceError.new("An active sponsor profile is required", field: :sponsor)
    end

    private_class_method :active_sponsor!
  end
end
