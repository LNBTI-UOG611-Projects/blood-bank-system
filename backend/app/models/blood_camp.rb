class BloodCamp < ApplicationRecord
  STATUSES = %w[draft pending_approval published completed cancelled].freeze

  belongs_to :blood_bank, class_name: "Institution"
  belongs_to :manager, class_name: "User", foreign_key: :managed_by
  belongs_to :approver, class_name: "User", foreign_key: :approved_by, optional: true
  has_many :donations, foreign_key: :camp_id, dependent: :restrict_with_error
  has_many :camp_sponsorships, foreign_key: :camp_id, dependent: :restrict_with_error

  validates :name, :starts_at, :ends_at, :venue, :district, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :ends_after_start

  scope :published, -> { where(status: "published") }
  scope :chronological, -> { order(:starts_at, :id) }

  def as_sponsor_json
    {
      id: id,
      name: name,
      venue: venue,
      district: district,
      starts_at: starts_at,
      ends_at: ends_at,
      organiser_name: organiser_name,
      organiser_phone: organiser_phone,
      expected_donors: expected_donors,
      capacity: capacity,
      status: status,
      blood_bank: blood_bank.as_api_json
    }
  end

  private

  def ends_after_start
    return if starts_at.blank? || ends_at.blank? || ends_at > starts_at

    errors.add(:ends_at, "must be after the start time")
  end
end
