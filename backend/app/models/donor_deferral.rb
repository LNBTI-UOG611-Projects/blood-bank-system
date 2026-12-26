# FR-23 (Should): a recorded period when a donor must not be called up (schema v1, table 14).
# Shared model: the TECHNICIAN records deferrals (PRD FR-23); the Medical Officer only reads them.
# category_code is a short synthetic code, never a medical narrative (PRD §7, FR-04).
class DonorDeferral < ApplicationRecord
  # Synthetic codes for the prototype. The system never decides a clinical deferral policy (PRD glossary).
  CATEGORY_CODES = %w[temporary short_interval travel review other].freeze

  belongs_to :donor
  belongs_to :recorder, class_name: "User", foreign_key: :recorded_by

  validates :category_code, inclusion: { in: CATEGORY_CODES }
  validates :start_date, presence: true
  validate :end_after_start

  # Active on a day: started, and no end date or the end date is today or later
  scope :active_on, ->(day = Date.current) { where("donor_deferrals.start_date <= ?", day).where("donor_deferrals.end_date IS NULL OR donor_deferrals.end_date >= ?", day) }

  def active?(day = Date.current) = start_date <= day && (end_date.nil? || end_date >= day)

  def as_technician_json
    { id: id, donor_id: donor_id, donor_name: donor.full_name, active: active?, category_code: category_code, start_date: start_date,
      end_date: end_date, recorded_at: created_at }
  end

  private

  def end_after_start
    errors.add(:end_date, "must be on or after the start date") if end_date && start_date && end_date < start_date
  end
end
