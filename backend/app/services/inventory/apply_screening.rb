module Inventory
  # PRD §5.2 rows driven by screening. Must run inside a transaction.
  class ApplyScreening
    def self.call(unit:, actor:)
      return unit if BloodUnit::TERMINAL.include?(unit.state)

      status = unit.screening_event&.status
      case status
      when "Passed"
        if unit.state == "PendingScreening"
          reasons = unit.block_reasons(Time.current, allow_reserved: false) - ["state is PendingScreening"]
          if reasons.empty?
            unit.transition_to!("Available", actor: actor, reason: "Screening Passed (synthetic)")
            Audit.record!(action: "unit.available", record: unit, actor: actor)
          end
        end
      when "Failed"
        Quarantine.call(unit: unit, actor: actor, reason: "Screening status Failed (synthetic)")
      when "Pending"
        if %w[Available Reserved].include?(unit.state)
          Quarantine.call(unit: unit, actor: actor, reason: "Screening corrected to Pending")
        end
      end
      unit
    end
  end
end
