module HospitalRequests
  class Create
    ALLOWED_ATTRIBUTES = %i[
      blood_bank_id ward reference_code blood_group component_type
      quantity_requested urgency needed_by note
    ].freeze

    # FR-04: no patient identity. The same words as the form's own check, plus ID-shaped numbers.
    IDENTIFYING_NOTE = /\b(patient|nic|national\s+id|passport)\b/i

    def self.call!(actor:, attributes:, ip: nil)
      raise ServiceError.new("A hospital institution is required", field: :institution) unless actor.institution&.hospital?

      values = attributes.to_h.symbolize_keys.slice(*ALLOWED_ATTRIBUTES)
      link = assigned_link(actor.institution_id, values.delete(:blood_bank_id))

      BloodRequest.transaction do
        blood_request = BloodRequest.new(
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
        check!(blood_request)
        blood_request.save!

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

    # Only for NEW requests: an old request may of course have a needed-by time in the past.
    def self.check!(request)
      if request.needed_by && request.needed_by <= Time.current
        raise ServiceError.new("Needed-by time must be in the future", field: :needed_by)
      end
      if request.note.to_s.match?(IDENTIFYING_NOTE) || request.note.to_s.match?(BloodRequest::ID_LIKE)
        raise ServiceError.new("Remove patient or personal identifiers from the note", field: :note)
      end
      return unless request.ward.to_s.match?(BloodRequest::ID_LIKE)

      raise ServiceError.new("Remove the ID number from the ward", field: :ward)
    end

    private_class_method :assigned_link, :check!
  end
end
