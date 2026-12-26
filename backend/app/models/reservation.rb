# FR-20, FR-21, FR-31: holds ONE unit for ONE request for a short time (schema v1, table 16).
class Reservation < ApplicationRecord
  STATUSES = %w[active issued cancelled expired].freeze

  belongs_to :blood_request
  belongs_to :blood_unit
  belongs_to :reserver, class_name: "User", foreign_key: :reserved_by
  belongs_to :releaser, class_name: "User", foreign_key: :released_by, optional: true

  validates :status, inclusion: { in: STATUSES }
  validates :reserved_at, :expires_at, presence: true
  validates :release_reason, presence: true, if: -> { status == "cancelled" }

  scope :active, -> { where(status: "active") }
  # Active reservations whose time is up (the sweep job turns them into "expired")
  scope :overdue, -> { active.where("reservations.expires_at <= ?", Time.current) }

  def active? = status == "active"
  def current? = active? && expires_at > Time.current
  def expired? = expires_at <= Time.current # the hold time is over (the sweep then sets status "expired")

  def as_technician_json
    { id: id, blood_request_id: blood_request_id, blood_unit_id: blood_unit_id,
      blood_unit: { id: blood_unit_id, unit_code: blood_unit.unit_code },
      reserved_at: reserved_at, expires_at: expires_at, status: status }
  end
end
