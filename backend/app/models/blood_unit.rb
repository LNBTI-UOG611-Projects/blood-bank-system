class BloodUnit < ApplicationRecord
  STATUSES = %w[
    pending_screening available reserved issued discarded expired quarantined
  ].freeze
  SCREENING_STATUSES = %w[pending passed failed].freeze

  belongs_to :donation
  belongs_to :blood_bank, class_name: "Institution"
  belongs_to :rule_set
  belongs_to :creator, class_name: "User", foreign_key: :created_by
  belongs_to :discarder, class_name: "User", foreign_key: :discarded_by, optional: true
  has_many :reservations, dependent: :restrict_with_error
  has_many :screening_events, dependent: :restrict_with_error

  validates :unit_code, presence: true, uniqueness: true
  validates :blood_group, inclusion: { in: BloodTypes::GROUPS }
  validates :component_type, inclusion: { in: BloodTypes::COMPONENTS }
  validates :volume_ml,
            numericality: { only_integer: true, greater_than: 0 }
  validates :collected_at, :expires_at, presence: true
  validates :screening_status, inclusion: { in: SCREENING_STATUSES }
  validates :status, inclusion: { in: STATUSES }
  validates :discard_reason, presence: true, if: -> { status == "discarded" }
  validate :expiry_after_collection
  validate :available_needs_passed_screening

  scope :for_bank, ->(bank_id) { where(blood_bank_id: bank_id) }
  scope :available, lambda {
    where(status: "available", screening_status: "passed")
      .where("expires_at > ?", Time.current)
  }
  scope :fefo, -> { order(:expires_at, :id) }

  def terminal?
    %w[issued discarded expired].include?(status)
  end

  def available_now?
    status == "available" && screening_status == "passed" && expires_at > Time.current
  end

  def as_technician_json
    {
      id: id,
      unit_code: unit_code,
      donation_id: donation_id,
      blood_group: blood_group,
      component_type: component_type,
      volume_ml: volume_ml,
      collected_at: collected_at,
      expires_at: expires_at,
      storage_location: storage_location,
      screening_status: screening_status,
      status: status,
      lock_version: lock_version,
      discard_reason: discard_reason
    }
  end

  private

  def expiry_after_collection
    return if collected_at.blank? || expires_at.blank?

    errors.add(:expires_at, "must be after collection") if expires_at <= collected_at
  end

  def available_needs_passed_screening
    return unless status == "available" && screening_status != "passed"

    errors.add(:status, "requires passed screening")
  end
end
