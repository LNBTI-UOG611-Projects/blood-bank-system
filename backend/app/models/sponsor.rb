class Sponsor < ApplicationRecord
  belongs_to :user
  has_many :sponsorship_offers, dependent: :restrict_with_exception

  validates :display_name, presence: true
  validates :kind, inclusion: { in: %w[person organisation] }
end
