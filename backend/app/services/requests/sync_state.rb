# Moves an open request to the state its quantities imply (PRD §5.3).
# Must run inside the caller's transaction.
module Requests
  class SyncState
    ALLOCATION_STATES = %w[UnderReview WaitingForStock PartiallyReserved Reserved PartiallyIssued].freeze

    def self.call(request, actor:, reason: nil)
      request.reload
      request.assert_quantity_invariant!
      return request unless ALLOCATION_STATES.include?(request.state)

      target = request.allocation_state
      return request if target == request.state

      request.transition_to!(target, actor: actor, reason: reason)
      request
    end
  end
end
