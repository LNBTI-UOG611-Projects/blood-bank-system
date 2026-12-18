module Inventory
  # FR-18 / FR-41: stock numbers for ONE blood bank, using the ONE availability rule (BloodUnit.available).
  #
  # Shared on purpose — use it for every stock view so the numbers always match:
  #   Inventory::Stock.counts(bank_id)                  # { "O-" => { "red_cells" => 3, ... }, ... }
  #   Inventory::Stock.low_stock(bank_id, rule_set)     # groups below their threshold
  # Hospital requesters may see ONLY counts (aggregate numbers), never unit codes (PRD §7.2).
  module Stock
    module_function

    # Every group × component, zeros included, so a table never has holes
    def counts(bank_id)
      found = BloodUnit.available.for_bank(bank_id).group(:blood_group, :component_type).count
      BloodTypes::GROUPS.to_h do |group|
        [group, BloodTypes::COMPONENTS.to_h { |component| [component, found[[group, component]] || 0] }]
      end
    end

    def totals_by_group(counts)
      counts.transform_values { |by_component| by_component.values.sum }
    end

    # Groups whose available total is below the active rule set's threshold. nil = no rule set (fail closed).
    def low_stock(bank_id, rule_set, counts = counts(bank_id))
      return nil unless rule_set

      totals_by_group(counts).filter_map do |group, available|
        threshold = rule_set.low_stock_for(group)
        { blood_group: group, available: available, threshold: threshold } if threshold && available < threshold
      end
    end

    # Available units that expire inside the rule set's warning window, soonest first
    def expiring(bank_id, rule_set)
      return BloodUnit.none unless rule_set

      BloodUnit.expiring_within(rule_set.expiry_warning_days).for_bank(bank_id).fefo
    end
  end
end
