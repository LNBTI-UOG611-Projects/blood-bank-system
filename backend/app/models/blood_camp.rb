# FR-08, FR-09: a donation camp with an approval lifecycle (schema v1, table 8).
class BloodCamp < ApplicationRecord
  STATUSES = %w[draft pending_approval published completed cancelled].freeze

  belongs_to :blood_bank, class_name: "Institution"
  belongs_to :manager,  class_name: "User", foreign_key: :managed_by
  belongs_to :approver, class_name: "User", foreign_key: :approved_by, optional: true

  normalizes :name, with: ->(name) { name.squish }

  validates :name, :venue, :district, :starts_at, :ends_at, presence: true
  validates :status, inclusion: { in: STATUSES }
  validates :expected_donors, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
  validates :capacity, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validates :attended_count, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
  validate :ends_after_starts
  validate :bank_must_be_a_blood_bank

  scope :for_bank, ->(bank_id) { where(blood_bank_id: bank_id) }
  scope :newest_first, -> { order(created_at: :desc, id: :desc) }
  # Only published camps are visible to donors and sponsors (schema)
  scope :published, -> { where(status: "published") }

  def draft? = status == "draft"

  def as_api_json
    {
      id: id, blood_bank_id: blood_bank_id, blood_bank_name: blood_bank&.name,
      name: name, venue: venue, district: district,
      starts_at: starts_at, ends_at: ends_at,
      expected_donors: expected_donors, capacity: capacity,
      organiser_name: organiser_name, organiser_phone: organiser_phone,
      status: status, rejection_reason: rejection_reason,
      attended_count: attended_count, created_at: created_at
    }
  end

  def as_sponsor_json
    { id: id, name: name, venue: venue, district: district, starts_at: starts_at,
      ends_at: ends_at, expected_donors: expected_donors, capacity: capacity,
      blood_bank_name: blood_bank&.name, blood_bank: { id: blood_bank_id, name: blood_bank&.name } }
  end

  private

  def ends_after_starts
    return if starts_at.blank? || ends_at.blank?

    errors.add(:ends_at, "must be after the start time") if ends_at <= starts_at
  end

  def bank_must_be_a_blood_bank
    return if blood_bank.nil?

    errors.add(:blood_bank, "must be a blood bank") unless blood_bank.blood_bank?
  end
end
