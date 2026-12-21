class Donation < ApplicationRecord
  belongs_to :donor
  belongs_to :blood_bank, class_name: "Institution"
  belongs_to :camp, class_name: "BloodCamp", optional: true
  belongs_to :assessor, class_name: "User", foreign_key: :assessed_by, optional: true
  belongs_to :collector, class_name: "User", foreign_key: :collected_by
  has_many :blood_units, dependent: :restrict_with_error

  validates :collected_at, presence: true
  validates :precheck_outcome, inclusion: { in: %w[passed deferred] }
  validates :status, inclusion: { in: %w[completed incomplete] }
  validates :weight_kg, :haemoglobin, numericality: { greater_than: 0 }, allow_nil: true
  validates :volume_ml, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true

  scope :for_bank, ->(bank_id) { where(blood_bank_id: bank_id) }

  def as_technician_json
    {
      id: id,
      donor: donor.as_technician_json,
      collected_at: collected_at,
      weight_kg: weight_kg,
      haemoglobin: haemoglobin,
      precheck_outcome: precheck_outcome,
      volume_ml: volume_ml,
      status: status
    }
  end
end
