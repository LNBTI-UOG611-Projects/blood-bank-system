class HospitalBankLink < ApplicationRecord
  belongs_to :hospital, class_name: "Institution"
  belongs_to :blood_bank, class_name: "Institution"

  validates :blood_bank_id,
            uniqueness: {
              scope: :hospital_id,
              message: "is already linked to this hospital"
            }
  validate :institution_kinds_are_correct

  scope :active, -> { where(active: true) }

  private

  def institution_kinds_are_correct
    errors.add(:hospital, "must be a hospital") if hospital && !hospital.hospital?
    errors.add(:blood_bank, "must be a blood bank") if blood_bank && !blood_bank.blood_bank?
  end
end
