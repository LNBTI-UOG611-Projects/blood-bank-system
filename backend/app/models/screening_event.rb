# FR-14: a supplied synthetic status. The system records but never interprets results.
class ScreeningEvent < ApplicationRecord
  STATUSES = %w[Pending Passed Failed].freeze

  belongs_to :donation
  belongs_to :recorded_by, class_name: "User"

  validates :status, inclusion: { in: STATUSES }
  validates :scenario_reference, :recorded_at, presence: true

  def readonly? = persisted?
end
