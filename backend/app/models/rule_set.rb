# FR-16 / FR-45: one VERSION of the synthetic operational rules (schema v1, table 5).
# Values are test fixtures, NOT clinical advice (PRD A-5).
#
#   RuleSet.current!                    # the active version, or a ServiceError (fail closed)
#   rules.expiry_days_for("platelets")  # => 5
#   rules.low_stock_for("O-")           # => 5
#
# Records that USE a rule keep its id (e.g. blood_units.rule_set_id), so activating a new
# version never rewrites old outcomes. Only a draft can be edited.
class RuleSet < ApplicationRecord
  STATUSES = %w[draft active retired].freeze

  # The keys every version must have, with the synthetic values of version 1
  DEFAULT_SETTINGS = {
    "expiry_days" => { "whole_blood" => 35, "red_cells" => 42, "plasma" => 365, "platelets" => 5 },
    "low_stock" => { "A+" => 6, "A-" => 3, "B+" => 6, "B-" => 3, "AB+" => 3, "AB-" => 2, "O+" => 8, "O-" => 5 },
    "expiry_warning_days" => 7,
    "donation_interval_days" => 120,
    "reservation_minutes" => 30
  }.freeze

  # Allowed range for each number (keeps typing mistakes like 4200 out)
  LIMITS = {
    "expiry_days" => 1..3650, "low_stock" => 0..1000, "expiry_warning_days" => 1..60,
    "donation_interval_days" => 1..730, "reservation_minutes" => 5..240
  }.freeze

  belongs_to :creator,   class_name: "User", foreign_key: :created_by
  belongs_to :activator, class_name: "User", foreign_key: :activated_by, optional: true

  validates :version, presence: true, uniqueness: true, numericality: { only_integer: true, greater_than: 0 }
  validates :label, presence: true, length: { maximum: 80 }
  validates :status, inclusion: { in: STATUSES }
  validate :settings_complete_and_in_range, if: -> { new_record? || settings_changed? } # old versions stay valid if keys are added later
  validate :only_drafts_change, on: :update

  normalizes :label, with: ->(label) { label.squish }

  scope :newest_first, -> { order(version: :desc) }

  def self.active_set = find_by(status: "active")

  # FR-16: no active rule set means nothing may become available — the caller must stop.
  def self.current!
    active_set || raise(ServiceError.new("No active rule set. Ask the Admin to activate one (Rule settings).", field: :rule_set))
  end

  def self.next_version = (maximum(:version) || 0) + 1

  def draft?  = status == "draft"
  def active? = status == "active"

  def expiry_days_for(component) = settings.dig("expiry_days", component.to_s)
  def low_stock_for(group)       = settings.dig("low_stock", group.to_s)
  def expiry_warning_days        = settings["expiry_warning_days"]
  def donation_interval_days     = settings["donation_interval_days"]
  def reservation_minutes        = settings["reservation_minutes"]

  # Numbers typed in a form arrive as strings: "35" → 35. Unknown keys are dropped.
  def self.clean_settings(raw)
    raw = raw.to_h.deep_stringify_keys
    DEFAULT_SETTINGS.to_h do |key, default|
      value = raw[key]
      cleaned =
        if default.is_a?(Hash)
          default.keys.to_h { |k| [k, to_int(value.is_a?(Hash) ? value[k] : nil)] }
        else
          to_int(value)
        end
      [key, cleaned]
    end
  end

  def self.to_int(value)
    Integer(value.to_s, 10)
  rescue ArgumentError, TypeError
    nil
  end

  def as_api_json
    {
      id: id, version: version, label: label, status: status, settings: settings,
      created_by: created_by, created_by_name: creator&.full_name,
      activated_by: activated_by, activated_by_name: activator&.full_name, activated_at: activated_at,
      created_at: created_at, updated_at: updated_at
    }
  end

  private

  def settings_complete_and_in_range
    DEFAULT_SETTINGS.each do |key, default|
      range = LIMITS[key]
      if default.is_a?(Hash)
        default.each_key do |sub|
          value = settings.dig(key, sub)
          next if value.is_a?(Integer) && range.cover?(value)

          errors.add(:base, "#{key.humanize} for #{sub.tr('_', ' ')} must be a whole number from #{range.min} to #{range.max}")
        end
      else
        value = settings[key]
        errors.add(:base, "#{key.humanize} must be a whole number from #{range.min} to #{range.max}") unless value.is_a?(Integer) && range.cover?(value)
      end
    end
  end

  # FR-45: an active or retired version is history — it may only change status
  def only_drafts_change
    return if status_was == "draft"

    errors.add(:base, "An active or retired version cannot change. Make a new draft instead.") if settings_changed? || label_changed?
  end
end
