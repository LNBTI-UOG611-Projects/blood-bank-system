# FR-02 / FR-25: "hospital X may request blood from bank Y". Managed by the Admin.
class HospitalBankLink < ApplicationRecord
  belongs_to :hospital,   class_name: "Institution"
  belongs_to :blood_bank, class_name: "Institution"

  validates :blood_bank_id, uniqueness: { scope: :hospital_id, message: "is already linked to this hospital" }
  validate :correct_kinds

  scope :active, -> { where(active: true) }

  def as_api_json
    {
      id: id, active: active, created_at: created_at,
      hospital:   { id: hospital_id,   name: hospital&.name },
      blood_bank: { id: blood_bank_id, name: blood_bank&.name }
    }
  end

  private

  def correct_kinds
    errors.add(:hospital, "must be a hospital") if hospital && !hospital.hospital?
    errors.add(:blood_bank, "must be a blood bank") if blood_bank && !blood_bank.blood_bank?
  end
end
