class ScreeningEvent < ApplicationRecord
  STATUSES = %w[pending passed failed].freeze

  belongs_to :blood_unit
  belongs_to :recorder, class_name: "User", foreign_key: :recorded_by

  validates :status, inclusion: { in: STATUSES }
  validates :source_reference, :recorded_at, presence: true
  validates :correction_reason, presence: true, if: :changes_existing_result?

  def readonly?
    persisted?
  end

  private

  def changes_existing_result?
    previous = blood_unit&.screening_events&.order(recorded_at: :desc)&.first
    previous && previous.status != status
  end
end
