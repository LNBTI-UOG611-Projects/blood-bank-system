class BloodIssue < ApplicationRecord
  STATUSES = %w[initiated confirmed cancelled].freeze

  belongs_to :blood_request
  belongs_to :blood_unit
  belongs_to :reservation
  belongs_to :initiator, class_name: "User", foreign_key: :initiated_by
  belongs_to :confirmer, class_name: "User", foreign_key: :confirmed_by, optional: true

  validates :status, inclusion: { in: STATUSES }
  validates :initiated_at, presence: true
  validate :different_technicians

  scope :for_bank, ->(bank_id) { joins(:blood_unit).where(blood_units: { blood_bank_id: bank_id }) }

  def as_technician_json
    {
      id: id,
      blood_request_id: blood_request_id,
      blood_unit: blood_unit.as_technician_json,
      reservation_id: reservation_id,
      initiated_by: { id: initiator.id, name: initiator.full_name },
      initiated_at: initiated_at,
      confirmed_by: confirmer && { id: confirmer.id, name: confirmer.full_name },
      confirmed_at: confirmed_at,
      status: status,
      outcome: outcome
    }
  end

  private

  def different_technicians
    return if confirmed_by.blank? || confirmed_by != initiated_by

    errors.add(:confirmed_by, "must be a different technician")
  end
end
