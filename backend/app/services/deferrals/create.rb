module Deferrals
  class Create
    def self.call!(actor:, attributes:, ip: nil)
      deferral = DonorDeferral.create!(
        attributes.to_h.symbolize_keys.slice(:donor_id, :category_code, :start_date, :end_date).merge(recorder: actor)
      )
      Audit.record!(
        actor: actor,
        action: "donor_deferral.recorded",
        entity: deferral,
        ip: ip,
        details: { donor_id: deferral.donor_id, category_code: deferral.category_code }
      )
      deferral
    end
  end
end
