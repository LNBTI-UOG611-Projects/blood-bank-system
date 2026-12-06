# FR-13.
class Donation < ApplicationRecord
  belongs_to :blood_bank, class_name: "Institution"
  belongs_to :donor
  belongs_to :camp, optional: true
  belongs_to :recorded_by, class_name: "User"
  has_many :screening_events, dependent: :restrict_with_exception
  has_many :blood_units, dependent: :restrict_with_exception

  validates :collected_at, presence: true
  validates :completion_state, inclusion: { in: %w[Completed Incomplete] }
  validate :collected_not_in_future
  validate :camp_belongs_to_bank

  def latest_screening = screening_events.order(:recorded_at, :id).last

  private

  def collected_not_in_future
    errors.add(:collected_at, "cannot be in the future") if collected_at && collected_at > 5.minutes.from_now
  end

  def camp_belongs_to_bank
    errors.add(:camp, "belongs to another blood bank") if camp && camp.blood_bank_id != blood_bank_id
  end
end
