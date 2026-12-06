# Named, versioned synthetic rule values (PRD A-5, FR-16, FR-36, FR-45).
# Example values:
#   { "shelf_life_days" => { "WholeBlood" => 35, ... },
#     "donation_interval_days" => 120, "near_expiry_days" => 5,
#     "low_stock_threshold" => 3 }
class RuleSet < ApplicationRecord
  belongs_to :activated_by, class_name: "User", optional: true
  has_many :blood_units, dependent: :restrict_with_exception

  validates :version, presence: true, uniqueness: true
  validates :label, presence: true

  def self.active = find_by(active: true)

  def self.active!
    active || raise(Bbms::NoActiveRuleSet)
  end

  def shelf_life_days(component)
    values.dig("shelf_life_days", component)&.to_i
  end

  def donation_interval_days = values["donation_interval_days"]&.to_i
  def near_expiry_days = (values["near_expiry_days"] || 5).to_i
  def low_stock_threshold = (values["low_stock_threshold"] || 3).to_i

  # FR-45: activation is exclusive and audited; prior versions stay traceable.
  def activate!(actor:)
    transaction do
      RuleSet.where(active: true).where.not(id: id).update_all(active: false)
      update!(active: true, activated_by: actor, activated_at: Time.current)
    end
  end
end
