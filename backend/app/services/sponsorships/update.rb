module Sponsorships
  class Update
    ALLOWED_ATTRIBUTES = %i[
      camp_id support_type description quantity_detail delivery_date
    ].freeze

    def self.call!(actor:, offer:, attributes:, ip: nil)
      values = attributes.to_h.symbolize_keys.slice(*ALLOWED_ATTRIBUTES)

      CampSponsorship.transaction do
        offer.lock!
        unless offer.proposed?
          raise ServiceError.new(
            "Only proposed offers can be edited",
            field: :status,
            status: :conflict
          )
        end

        if values.key?(:camp_id)
          values[:camp] = BloodCamp.published.find(values.delete(:camp_id))
        end
        offer.update!(values)
        Audit.record!(
          actor: actor,
          action: "sponsorship.updated",
          entity: offer,
          ip: ip,
          details: {
            status: offer.status,
            camp_id: offer.camp_id,
            support_type: offer.support_type,
            quantity_detail: offer.quantity_detail,
            delivery_date: offer.delivery_date
          }
        )
        offer
      end
    end
  end
end
