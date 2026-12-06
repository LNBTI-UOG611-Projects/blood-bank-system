class Institution < ApplicationRecord
  KINDS = %w[blood_bank hospital].freeze

  has_many :users, dependent: :restrict_with_exception
  has_many :served_links, class_name: "ServiceLink", foreign_key: :blood_bank_id, dependent: :destroy
  has_many :serving_links, class_name: "ServiceLink", foreign_key: :hospital_id, dependent: :destroy
  has_many :served_hospitals, through: :served_links, source: :hospital
  has_many :serving_banks, through: :serving_links, source: :blood_bank

  validates :kind, inclusion: { in: KINDS }
  validates :name, presence: true, uniqueness: { scope: :kind }

  scope :blood_banks, -> { where(kind: "blood_bank") }
  scope :hospitals, -> { where(kind: "hospital") }
  scope :active, -> { where(active: true) }

  def blood_bank? = kind == "blood_bank"
  def hospital? = kind == "hospital"
end
