module HospitalRequests
  class Cancel
    def self.call!(actor:, blood_request:, reason: nil, ip: nil)
      cancellation_reason = reason.to_s.strip
      if cancellation_reason.blank?
        raise ServiceError.new("Give a reason for the cancellation", field: :reason)
      end

      BloodRequest.transaction do
        blood_request.lock!
        validate_transition!(blood_request)

        immediate = %w[submitted under_review].include?(blood_request.status) &&
                    blood_request.quantity_reserved.zero?
        next_status = immediate ? "cancelled" : "cancellation_requested"

        blood_request.update!(
          status: next_status,
          cancellation_reason: cancellation_reason
        )
        Audit.record!(
          actor: actor,
          action: immediate ? "blood_request.cancelled" : "blood_request.cancellation_requested",
          entity: blood_request,
          reason: cancellation_reason,
          ip: ip,
          details: { status: next_status, request_status: next_status }
        )
        blood_request
      end
    end

    def self.validate_transition!(blood_request)
      if blood_request.terminal? || blood_request.status == "cancellation_requested"
        raise ServiceError.new("This request can no longer be cancelled", field: :status, status: :conflict)
      end

      return unless blood_request.status == "fulfilled"

      raise ServiceError.new("A fulfilled request can no longer be cancelled", field: :status, status: :conflict)
    end

    private_class_method :validate_transition!
  end
end
