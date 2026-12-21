class RuleSet < ApplicationRecord
  STATUSES = %w[draft active retired].freeze

  belongs_to :creator, class_name: "User", foreign_key: :created_by

  validates :version, numericality: { only_integer: true, greater_than: 0 }, uniqueness: true
  validates :label, presence: true
  validates :status, inclusion: { in: STATUSES }

  scope :active, -> { where(status: "active") }
end
