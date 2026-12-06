# An authorized hospital → blood bank service relationship (FR-02).
class ServiceLink < ApplicationRecord
  belongs_to :blood_bank, class_name: "Institution"
  belongs_to :hospital, class_name: "Institution"

  validates :hospital_id, uniqueness: { scope: :blood_bank_id }
  validate :kinds_match

  scope :active, -> { where(active: true) }

  private

  def kinds_match
    errors.add(:blood_bank, "must be a blood bank") unless blood_bank&.blood_bank?
    errors.add(:hospital, "must be a hospital") unless hospital&.hospital?
  end
end
