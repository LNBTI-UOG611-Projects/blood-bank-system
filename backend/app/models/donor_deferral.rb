class DonorDeferral < ApplicationRecord
  CATEGORIES = %w[low_haemoglobin recent_travel temporary_other].freeze

  belongs_to :donor
  belongs_to :recorder, class_name: "User", foreign_key: :recorded_by

  validates :category_code, inclusion: { in: CATEGORIES }
  validates :start_date, presence: true
  validate :end_date_not_before_start

  scope :active, -> { where("start_date <= ? AND (end_date IS NULL OR end_date >= ?)", Date.current, Date.current) }

  def as_technician_json
    {
      id: id,
      donor_id: donor_id,
      donor_name: donor.full_name,
      category_code: category_code,
      start_date: start_date,
      end_date: end_date,
      active: start_date <= Date.current && (end_date.nil? || end_date >= Date.current),
      recorded_by: recorder.full_name
    }
  end

  private

  def end_date_not_before_start
    return if end_date.blank? || start_date.blank? || end_date >= start_date

    errors.add(:end_date, "cannot be before start date")
  end
end
