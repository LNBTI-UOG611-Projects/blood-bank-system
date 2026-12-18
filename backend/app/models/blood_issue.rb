# FR-32, FR-34: issue of a reserved unit, confirmed by a SECOND technician (schema v1, table 17).
class BloodIssue < ApplicationRecord
  STATUSES = %w[initiated confirmed cancelled].freeze

  belongs_to :blood_request
  belongs_to :blood_unit
  belongs_to :reservation
  belongs_to :initiator, class_name: "User", foreign_key: :initiated_by
  belongs_to :confirmer, class_name: "User", foreign_key: :confirmed_by, optional: true

  validates :status, inclusion: { in: STATUSES }
  validates :initiated_at, presence: true
  validate :two_different_people

  private

  def two_different_people
    errors.add(:confirmed_by, "must be a different technician") if confirmed_by.present? && confirmed_by == initiated_by
  end
end
