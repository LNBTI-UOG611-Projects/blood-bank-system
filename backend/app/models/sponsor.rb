# FR-11: sponsor profile linked to a sponsor login (schema v1, table 7).
class Sponsor < ApplicationRecord
  TYPES = %w[person organisation].freeze

  belongs_to :user
  has_many :camp_sponsorships, dependent: :restrict_with_error

  validates :sponsor_type, inclusion: { in: TYPES }
  validates :contact_person, :phone, presence: true
  validates :organisation_name, presence: true, if: -> { sponsor_type == "organisation" }

  def display_name = organisation_name.presence || contact_person
end