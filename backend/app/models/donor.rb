class Donor < ApplicationRecord
  belongs_to :user, optional: true
  has_many :donations, dependent: :restrict_with_error
  has_many :donor_deferrals, dependent: :restrict_with_error

  validates :full_name, :date_of_birth, :sex, :phone, :district, presence: true
  validates :phone, uniqueness: true

  scope :active, -> { where(status: "active") }

  def as_technician_json
    {
      id: id,
      donor_code: "DN-#{id.to_s.rjust(5, '0')}",
      full_name: full_name,
      blood_group: blood_group,
      date_of_birth: date_of_birth,
      district: district,
      status: status,
      active_deferral: donor_deferrals.active.order(end_date: :desc).first&.as_technician_json
    }
  end
end
