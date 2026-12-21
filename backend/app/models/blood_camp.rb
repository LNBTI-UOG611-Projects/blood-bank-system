class BloodCamp < ApplicationRecord
  belongs_to :blood_bank, class_name: "Institution"
  has_many :donations, foreign_key: :camp_id, dependent: :restrict_with_error
end
