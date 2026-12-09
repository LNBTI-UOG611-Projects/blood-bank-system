class Institution < ApplicationRecord
  KINDS = %w[blood_bank hospital].freeze

  has_many :users, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: true
  validates :kind, inclusion: { in: KINDS }
end
