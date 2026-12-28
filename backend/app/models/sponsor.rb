# FR-11: sponsor profile linked to a sponsor login (schema v1, table 7).
class Sponsor < ApplicationRecord
  TYPES = %w[person organisation].freeze

  belongs_to :user
  has_many :camp_sponsorships, dependent: :restrict_with_error

  validates :sponsor_type, inclusion: { in: TYPES }
  validates :contact_person, :phone, presence: true
  validates :organisation_name, presence: true, if: :organisation?
  validate :user_has_sponsor_role

  scope :active, -> { where(active: true) }

  def organisation?
    sponsor_type == "organisation"
  end

  def display_name
    organisation? ? organisation_name : contact_person
  end

  def as_api_json
    {
      id: id,
      sponsor_type: sponsor_type,
      organisation_name: organisation_name,
      contact_person: contact_person,
      phone: phone,
      active: active,
      display_name: display_name,
      email: user.email,
      member_since: created_at
    }
  end

  private

  def user_has_sponsor_role
    return if user&.sponsor?

    errors.add(:user, "must have the sponsor role")
  end
end
