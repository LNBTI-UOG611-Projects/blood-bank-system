# PRD §5.3 cancellation rules (AC-17).
#  - Before allocation: Cancelled.
#  - After allocation: CancellationRequested; staff then close it, releasing valid
#    unissued reservations. Issued units are never reversed.
module Requests
  class Cancel
    PRE_ALLOCATION = %w[Submitted UnderReview].freeze

    def self.request!(request:, actor:, reason:)
      to = PRE_ALLOCATION.include?(request.state) ? "Cancelled" : "CancellationRequested"
      Transition.call(request: request, to: to, actor: actor, reason: reason)
    end

    # Staff close a CancellationRequested request.
    def self.close!(request:, actor:, reason:)
      ApplicationRecord.transaction do
        request.lock!
        request.reservations.active.lock.each do |res|
          ReleaseReservation.release!(reservation: res, actor: actor, reason: "Request cancelled", sync: false)
        end
        to = request.quantity_issued.positive? ? "ClosedPartiallyFulfilled" : "Cancelled"
        Transition.call(request: request.reload, to: to, actor: actor, reason: reason)
      end
    end
  end
end
