# FR-20/FR-21/FR-31.
class Reservation < ApplicationRecord
  STATES = %w[Active Issued Cancelled Expired].freeze

  belongs_to :hospital_request
  belongs_to :blood_unit
  belongs_to :created_by, class_name: "User"
  belongs_to :released_by, class_name: "User", optional: true
  has_many :issues, dependent: :restrict_with_exception

  validates :state, inclusion: { in: STATES }

  scope :active, -> { where(state: "Active") }
  scope :lapsed, ->(at = Time.current) { active.where("reservations.expires_at <= ?", at) }

  def current?(at = Time.current) = state == "Active" && expires_at > at
end
