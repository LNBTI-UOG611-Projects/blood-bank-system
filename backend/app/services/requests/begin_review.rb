# Technician begins review, then the request moves to its allocation state.
module Requests
  class BeginReview
    def self.call(request:, actor:)
      ApplicationRecord.transaction do
        Transition.call(request: request, to: "UnderReview", actor: actor)
        SyncState.call(request, actor: actor, reason: "Review complete")
      end
    end
  end
end
