class Reservation < ApplicationRecord
  STATUSES = %w[active issued cancelled expired].freeze

  belongs_to :blood_request
  belongs_to :blood_unit
  belongs_to :reserver, class_name: "User", foreign_key: :reserved_by
  belongs_to :releaser, class_name: "User", foreign_key: :released_by, optional: true

  validates :status, inclusion: { in: STATUSES }
  validates :reserved_at, :expires_at, presence: true
  validate :expiry_after_reservation

  scope :active, -> { where(status: "active") }

  def expired?
    expires_at <= Time.current
  end

  def as_technician_json
    {
      id: id,
      blood_request_id: blood_request_id,
      blood_unit: blood_unit.as_technician_json,
      reserved_at: reserved_at,
      expires_at: expires_at,
      status: status
    }
  end

  private

  def expiry_after_reservation
    return if reserved_at.blank? || expires_at.blank?

    errors.add(:expires_at, "must be after reservation") if expires_at <= reserved_at
  end
end
