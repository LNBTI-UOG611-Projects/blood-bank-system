module HospitalRequests
  class Create
    ALLOWED_ATTRIBUTES = %i[
      blood_bank_id ward reference_code blood_group component_type
      quantity_requested urgency needed_by note
    ].freeze

    def self.call!(actor:, attributes:, ip: nil)
      raise ServiceError.new("A hospital institution is required", field: :institution) unless actor.institution&.hospital?

      values = attributes.to_h.symbolize_keys.slice(*ALLOWED_ATTRIBUTES)
      link = assigned_link(actor.institution_id, values.delete(:blood_bank_id))

      BloodRequest.transaction do
        blood_request = BloodRequest.create!(
          values.merge(
            hospital: actor.institution,
            blood_bank: link.blood_bank,
            requester: actor,
            quantity_reserved: 0,
            quantity_issued: 0,
            status: "submitted",
            tier_entered_at: Time.current
          )
        )

        Audit.record!(
          actor: actor,
          action: "blood_request.created",
          entity: blood_request,
          ip: ip,
          details: {
            hospital_id: blood_request.hospital_id,
            blood_bank_id: blood_request.blood_bank_id,
            blood_group: blood_request.blood_group,
            component_type: blood_request.component_type,
            quantity_requested: blood_request.quantity_requested,
            urgency: blood_request.urgency,
            request_status: blood_request.status
          }
        )
        blood_request
      end
    end

    def self.assigned_link(hospital_id, requested_bank_id)
      links = HospitalBankLink.active.where(hospital_id: hospital_id)
      link = requested_bank_id.present? ? links.find_by(blood_bank_id: requested_bank_id) : links.first
      return link if link

      raise ServiceError.new("The hospital is not linked to that blood bank", field: :blood_bank_id)
    end

    private_class_method :assigned_link
  end
end
