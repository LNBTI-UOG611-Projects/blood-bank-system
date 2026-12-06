# Expected, user-explainable failures. Rendered by ApplicationController with a
# stable machine-readable code (PRD §7.3: errors are never success-shaped).
module Bbms
  class Error < StandardError
    attr_reader :status, :code, :details

    def initialize(message = nil, status: 422, code: "VALIDATION_FAILED", details: nil)
      super(message)
      @status = status
      @code = code
      @details = details
    end
  end

  class Unauthenticated < Error
    def initialize(message = "Sign in to continue.")
      super(message, status: 401, code: "UNAUTHENTICATED")
    end
  end

  class Forbidden < Error
    def initialize(message = "You do not have access to this record or action.")
      super(message, status: 403, code: "FORBIDDEN")
    end
  end

  class Conflict < Error
    def initialize(message = "The record changed. Refresh and try again.", details: nil)
      super(message, status: 409, code: "CONFLICT", details: details)
    end
  end

  class IllegalTransition < Error
    def initialize(entity, from, to)
      super("#{entity} cannot move from #{from} to #{to}.", status: 409, code: "ILLEGAL_TRANSITION", details: { from: from, to: to })
    end
  end

  # A hard safety block (screening, expiry, discard, quarantine, scope). No role can override.
  class HardBlock < Error
    def initialize(message, reasons: [])
      super(message, status: 409, code: "HARD_BLOCK", details: { reasons: reasons })
    end
  end

  class QuantityInvariant < Error
    def initialize(message = "This would exceed the requested quantity.")
      super(message, status: 422, code: "QUANTITY_INVARIANT")
    end
  end

  class NoActiveRuleSet < Error
    def initialize(message = "No active synthetic rule set. No result can be produced.")
      super(message, status: 422, code: "NO_ACTIVE_RULE_SET")
    end
  end

  class SelfConfirmation < Error
    def initialize(message = "A different technician must confirm this issue.")
      super(message, status: 403, code: "SELF_CONFIRMATION")
    end
  end
end
