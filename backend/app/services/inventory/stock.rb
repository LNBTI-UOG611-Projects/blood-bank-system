# FR-18/FR-41: stock by group/component plus warnings, using the shared
# BloodUnit.available predicate so counts reconcile with reservation (AC-10, AC-22).
module Inventory
  class Stock
    def initialize(blood_bank_id:, at: Time.current)
      @blood_bank_id = blood_bank_id
      @at = at
      @rules = RuleSet.active
    end

    def summary
      counts = BloodUnit.available(@at).where(blood_bank_id: @blood_bank_id)
                        .group(:blood_group, :component).count
      threshold = @rules&.low_stock_threshold || 3
      rows = Bbms::Vocabulary::BLOOD_GROUPS.product(Bbms::Vocabulary::COMPONENTS).map do |group, component|
        n = counts.fetch([group, component], 0)
        { blood_group: group, component: component, available: n, low_stock: n < threshold }
      end
      { rows: rows, low_stock_threshold: threshold, rule_set: @rules&.version, last_updated_at: @at, synthetic: true }
    end

    # Aggregate counts only — what a hospital is allowed to see (FR-18, AC-04).
    def aggregate_for_hospital
      summary.slice(:last_updated_at, :synthetic).merge(
        rows: summary[:rows].map { |r| r.slice(:blood_group, :component, :available) }
      )
    end

    def near_expiry(days: @rules&.near_expiry_days || 5)
      BloodUnit.available(@at).where(blood_bank_id: @blood_bank_id)
               .where("blood_units.expires_at <= ?", @at + days.days).fefo
    end
  end
end
