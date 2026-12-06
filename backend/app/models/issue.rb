# FR-32/FR-34: two distinct technicians; confirmed issues are immutable.
class Issue < ApplicationRecord
  belongs_to :hospital_request
  belongs_to :blood_unit
  belongs_to :reservation
  belongs_to :initiated_by, class_name: "User"
  belongs_to :confirmed_by, class_name: "User", optional: true

  validates :state, inclusion: { in: %w[PendingConfirmation Confirmed Abandoned] }

  scope :pending, -> { where(state: "PendingConfirmation") }

  def readonly?
    persisted? && state_in_database == "Confirmed"
  end
end
