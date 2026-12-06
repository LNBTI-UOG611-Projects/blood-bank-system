# Final hard-block checks shared by initiate and confirm (FR-32/FR-33). No role
# can override these.
module Issues
  module Checks
    module_function

    def assert_issuable!(reservation, actor, at: Time.current)
      unit = reservation.blood_unit.lock!
      raise Bbms::Forbidden if unit.blood_bank_id != actor.blood_bank_id

      reasons = []
      unless Requests::SyncState::ALLOCATION_STATES.include?(reservation.hospital_request.state)
        reasons << "request is #{reservation.hospital_request.state}"
      end
      reasons << "reservation is #{reservation.state}" unless reservation.state == "Active"
      reasons << "reservation expired" if reservation.expires_at <= at
      reasons.concat(unit.block_reasons(at, allow_reserved: true))
      return if reasons.empty?

      raise Bbms::HardBlock.new("Issue blocked: #{reasons.join(', ')}.", reasons: reasons)
    end
  end
end
