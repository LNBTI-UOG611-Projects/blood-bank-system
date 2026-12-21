class Institution < ApplicationRecord
  KINDS = %w[hospital blood_bank].freeze

  BANK_TYPES = %w[
    national_centre
    cluster_centre
    hospital_bank
  ].freeze

  has_many :users, dependent: :restrict_with_error

  has_many :hospital_links,
           class_name: "HospitalBankLink",
           foreign_key: :hospital_id,
           dependent: :restrict_with_error

  has_many :blood_bank_links,
           class_name: "HospitalBankLink",
           foreign_key: :blood_bank_id,
           dependent: :restrict_with_error

  has_many :requested_blood_requests,
           class_name: "BloodRequest",
           foreign_key: :hospital_id,
           dependent: :restrict_with_error

  has_many :received_blood_requests,
           class_name: "BloodRequest",
           foreign_key: :blood_bank_id,
           dependent: :restrict_with_error

  has_many :blood_units,
           foreign_key: :blood_bank_id,
           dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: true
  validates :kind, inclusion: { in: KINDS }
  validates :bank_type, inclusion: { in: BANK_TYPES }, allow_nil: true

  validate :bank_type_belongs_to_blood_bank

  scope :active, -> { where(active: true) }

  def hospital?
    kind == "hospital"
  end

  def blood_bank?
    kind == "blood_bank"
  end

  def as_api_json
    {
      id: id,
      name: name,
      kind: kind,
      district: district,
      phone: phone,
      bank_type: bank_type,
      active: active
    }
  end

  private

  def bank_type_belongs_to_blood_bank
    return if bank_type.blank? || blood_bank?

    errors.add(:bank_type, "is only allowed for a blood bank")
  end
end
