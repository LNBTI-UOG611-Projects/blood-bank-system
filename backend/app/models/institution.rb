class Institution < ApplicationRecord
  KINDS = %w[blood_bank hospital].freeze
  BANK_TYPES = %w[national_centre cluster_centre hospital_bank].freeze

  has_many :users, dependent: :restrict_with_error

  # Links where this institution is the HOSPITAL (the banks it may request from)
  has_many :bank_links, class_name: "HospitalBankLink", foreign_key: :hospital_id, dependent: :restrict_with_error
  # Links where this institution is the BLOOD BANK (the hospitals it serves)
  has_many :hospital_links, class_name: "HospitalBankLink", foreign_key: :blood_bank_id, dependent: :restrict_with_error

  normalizes :name, with: ->(name) { name.squish }

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :kind, inclusion: { in: KINDS }
  validates :bank_type, inclusion: { in: BANK_TYPES }, allow_nil: true
  validate :bank_type_only_for_blood_banks
  validate :kind_cannot_change, on: :update

  scope :blood_banks, -> { where(kind: "blood_bank") }
  scope :hospitals,   -> { where(kind: "hospital") }
  scope :active,      -> { where(active: true) }

  def blood_bank? = kind == "blood_bank"
  def hospital?   = kind == "hospital"

  # FR-25: the ACTIVE blood banks this hospital may send requests to.
  # Teammates: use this when a hospital requester picks a bank (and check it again on save).
  def linked_blood_banks
    Institution.active.blood_banks.where(id: bank_links.where(active: true).select(:blood_bank_id))
  end

  # The ACTIVE hospitals this blood bank serves
  def linked_hospitals
    Institution.active.hospitals.where(id: hospital_links.where(active: true).select(:hospital_id))
  end

  def as_api_json
    {
      id: id, name: name, kind: kind, district: district, phone: phone,
      bank_type: bank_type, active: active, created_at: created_at
    }
  end

  private

  def bank_type_only_for_blood_banks
    errors.add(:bank_type, "is only for blood banks") if bank_type.present? && !blood_bank?
  end

  # Changing a bank into a hospital would break every record that points to it
  def kind_cannot_change
    errors.add(:kind, "cannot be changed after creation") if kind_changed?
  end
end
