# FR-25: hospital submits a non-identifying request. Idempotent on idempotency_key.
module Requests
  class Submit
    def self.call(requester:, attrs:, idempotency_key: nil)
      if idempotency_key.present?
        existing = HospitalRequest.find_by(requester: requester, idempotency_key: idempotency_key)
        return existing if existing
      end

      ApplicationRecord.transaction do
        now = Time.current
        request = HospitalRequest.create!(
          attrs.merge(requester: requester, hospital_id: requester.hospital_id,
                      state: "Submitted", submitted_at: now, tier_entered_at: now,
                      quantity_issued: 0, idempotency_key: idempotency_key.presence)
        )
        request.state_transitions.create!(to_state: "Submitted", actor: requester, created_at: now)
        Audit.record!(action: "request.submitted", record: request, actor: requester,
                      changes: request.slice(:blood_group, :component, :quantity_requested, :urgency))
        request
      end
    rescue ActiveRecord::RecordNotUnique
      HospitalRequest.find_by!(requester: requester, idempotency_key: idempotency_key)
    end
  end
end
