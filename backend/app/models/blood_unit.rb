# FR-15 – FR-22: one bag of blood or a component (schema v1, table 12).
#
# AD-8: there is ONE availability rule for the whole system — BloodUnit.available.
# Dashboards, hospital stock, reservation and issue must all use it (never write the WHERE again).
class BloodUnit < ApplicationRecord
  STATUSES = %w[pending_screening available reserved issued discarded expired quarantined].freeze
  TERMINAL = %w[issued discarded expired].freeze # never changed back (PRD §5.1 rule 8)
  SCREENING_STATUSES = %w[pending passed failed].freeze

  belongs_to :donation
  belongs_to :blood_bank, class_name: "Institution"
  belongs_to :rule_set
  belongs_to :creator,   class_name: "User", foreign_key: :created_by
  belongs_to :discarder, class_name: "User", foreign_key: :discarded_by, optional: true
  has_many :reservations,     dependent: :restrict_with_error
  has_many :screening_events, dependent: :restrict_with_error

  validates :unit_code, presence: true, uniqueness: true
  validates :blood_group, inclusion: { in: BloodTypes::GROUPS }
  validates :component_type, inclusion: { in: BloodTypes::COMPONENTS }
  validates :volume_ml, numericality: { only_integer: true, greater_than: 0 }
  validates :collected_at, :expires_at, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :screening_status, inclusion: { in: SCREENING_STATUSES }
  validate :expiry_after_collection
  validate :available_needs_passed_screening
  validates :discard_reason, presence: true, if: -> { status == "discarded" }

  scope :for_bank, ->(bank_id) { where(blood_bank_id: bank_id) }

  # The ONE rule (AD-8, FR-16, PRD §5.1): status available + screening passed + not yet expired.
  # "Expired" means now >= expires_at, so a unit expiring exactly now is NOT available.
  scope :available, -> { where(status: "available", screening_status: "passed").where("blood_units.expires_at > ?", Time.current) }

  # Available units that expire within the next `days` days (expiry warnings, FR-18)
  scope :expiring_within, ->(days) { available.where("blood_units.expires_at <= ?", days.days.from_now) }

  # FR-19: first expiry first out, then the stable id
  scope :fefo, -> { order(:expires_at, :id) }

  def expired?  = expires_at <= Time.current
  def terminal? = TERMINAL.include?(status)
  def available_now? = status == "available" && screening_status == "passed" && !expired?

  def as_technician_json
    { id: id, unit_code: unit_code, donation_id: donation_id, blood_group: blood_group,
      component_type: component_type, volume_ml: volume_ml, collected_at: collected_at,
      expires_at: expires_at, storage_location: storage_location, screening_status: screening_status,
      status: status, discard_reason: discard_reason }
  end

  private

  def expiry_after_collection
    return if collected_at.blank? || expires_at.blank?

    errors.add(:expires_at, "must be after the collection time") if expires_at <= collected_at
  end

  def available_needs_passed_screening
    errors.add(:status, "can be available only after screening passed") if status == "available" && screening_status != "passed"
  end
end
