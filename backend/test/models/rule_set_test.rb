require "test_helper"

# FR-16 / FR-45: versioned synthetic rules
class RuleSetTest < ActiveSupport::TestCase
  def draft(settings = RuleSet::DEFAULT_SETTINGS)
    RuleSet.new(version: 9, label: "Draft", settings: settings, status: "draft", created_by: users(:admin).id)
  end

  test "the default settings are valid" do
    assert draft.valid?, draft.errors.full_messages.to_sentence
  end

  test "a missing or out-of-range value is refused" do
    bad = RuleSet::DEFAULT_SETTINGS.deep_dup
    bad["expiry_days"]["platelets"] = 0
    bad.delete("reservation_minutes")
    rule_set = draft(bad)
    assert_not rule_set.valid?
    assert_equal 2, rule_set.errors[:base].size
  end

  test "numbers typed as text are cleaned, unknown keys dropped" do
    raw = { "expiry_days" => { "whole_blood" => "35", "red_cells" => "42", "plasma" => "365", "platelets" => "5" },
            "low_stock" => RuleSet::DEFAULT_SETTINGS["low_stock"].transform_values(&:to_s),
            "expiry_warning_days" => "7", "donation_interval_days" => "120", "reservation_minutes" => "30",
            "hack" => "x" }
    assert_equal RuleSet::DEFAULT_SETTINGS, RuleSet.clean_settings(raw)
    assert_nil RuleSet.clean_settings({ "expiry_warning_days" => "7.5" })["expiry_warning_days"]
  end

  test "an active version cannot change its values (history stays true)" do
    active = rule_sets(:active)
    active.settings = active.settings.merge("expiry_warning_days" => 3)
    assert_not active.valid?
  end

  test "current! fails closed when nothing is active" do
    assert_equal rule_sets(:active), RuleSet.current!
    rule_sets(:active).update_column(:status, "retired")
    assert_raises(ServiceError) { RuleSet.current! }
  end

  test "helpers read the values" do
    rules = rule_sets(:active)
    assert_equal 5, rules.expiry_days_for("platelets")
    assert_equal 5, rules.low_stock_for("O-")
    assert_equal 30, rules.reservation_minutes
  end
end
