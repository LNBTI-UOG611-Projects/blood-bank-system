# FR-10: a donor's booking at a blood bank OR registration for a camp (schema v1, table 9).
class Appointment < ApplicationRecord
  STATUSES = %w[booked attended cancelled no_show].freeze

  belongs_to :donor
  belongs_to :blood_bank, class_name: "Institution", optional: true
  belongs_to :camp, class_name: "BloodCamp", optional: true

  validates :scheduled_at, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :exactly_one_target
  validate :camp_must_be_published, on: :create
  validate :not_already_registered, on: :create

  scope :active, -> { where.not(status: "cancelled") }
  scope :newest_first, -> { order(scheduled_at: :desc, id: :desc) }

  def booked? = status == "booked"

  def as_api_json
    {
      id: id, camp_id: camp_id, blood_bank_id: blood_bank_id,
      scheduled_at: scheduled_at, status: status, created_at: created_at
    }
  end

  private

  # Schema CHECK: exactly one of blood_bank_id / camp_id
  def exactly_one_target
    return if [blood_bank_id, camp_id].compact.size == 1

    errors.add(:base, "Choose either a blood bank or a camp")
  end

  def camp_must_be_published
    return if camp.nil?

    errors.add(:camp, "is not open for registration") unless camp.status == "published"
  end

  def not_already_registered
    return if camp_id.nil? || donor_id.nil?

    errors.add(:base, "You are already registered for this camp") if Appointment.active.exists?(donor_id: donor_id, camp_id: camp_id)
  end
end