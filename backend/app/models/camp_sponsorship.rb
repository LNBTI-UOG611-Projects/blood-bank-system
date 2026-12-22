# FR-11, FR-12: a non-monetary support offer for a camp (schema v1, table 10). NO money columns (AC-07).
class CampSponsorship < ApplicationRecord
  SUPPORT_TYPES = %w[publicity refreshments venue transport other].freeze
  STATUSES = %w[proposed accepted declined withdrawn fulfilled].freeze

  belongs_to :camp, class_name: "BloodCamp"
  belongs_to :sponsor
  belongs_to :decider, class_name: "User", foreign_key: :decided_by, optional: true

  validates :support_type, inclusion: { in: SUPPORT_TYPES }
  validates :status, inclusion: { in: STATUSES }
  validates :description, presence: true

  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  def proposed? = status == "proposed"

  def as_api_json
    {
      id: id, camp_id: camp_id, camp_name: camp&.name, sponsor_name: sponsor&.display_name,
      support_type: support_type, description: description, quantity_detail: quantity_detail,
      delivery_date: delivery_date, status: status, decided_at: decided_at, created_at: created_at
    }
  end
end