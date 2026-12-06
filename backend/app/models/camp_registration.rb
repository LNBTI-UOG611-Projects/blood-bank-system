# FR-10 (Should): donor preregistration.
class CampRegistration < ApplicationRecord
  STATUSES = %w[Registered Attended NoShow Cancelled].freeze

  belongs_to :camp
  belongs_to :donor

  validates :status, inclusion: { in: STATUSES }
  validates :donor_id, uniqueness: { scope: :camp_id, message: "is already registered for this camp" }
end
