# FR-14: history of every supplied screening status for a unit (schema v1, table 13). Never edited.
class ScreeningEvent < ApplicationRecord
  STATUSES = %w[pending passed failed].freeze

  belongs_to :blood_unit
  belongs_to :recorder, class_name: "User", foreign_key: :recorded_by

  validates :status, inclusion: { in: STATUSES }
  validates :source_reference, :recorded_at, presence: true

  # Append-only: a correction is a NEW event with correction_reason
  def readonly? = persisted?
end
