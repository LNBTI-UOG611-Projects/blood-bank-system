# FR-11, FR-12: a non-monetary support offer for a camp (schema v1, table 10). NO money columns (AC-07).
class CampSponsorship < ApplicationRecord
  SUPPORT_TYPES = %w[publicity refreshments venue transport other].freeze
  STATUSES = %w[proposed accepted declined withdrawn fulfilled].freeze
  TERMINAL_STATUSES = %w[declined withdrawn fulfilled].freeze

  belongs_to :camp, class_name: "BloodCamp"
  belongs_to :sponsor
  belongs_to :decider, class_name: "User", foreign_key: :decided_by, optional: true

  validates :support_type, inclusion: { in: SUPPORT_TYPES }
  validates :description, presence: true
  validates :status, inclusion: { in: STATUSES }
  validate :camp_is_published_on_create, on: :create
  validate :no_duplicate_active_offer, on: :create

  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  def proposed?
    status == "proposed"
  end

  def terminal?
    TERMINAL_STATUSES.include?(status)
  end

  # What the Camp manager sees when reviewing offers
  def as_api_json
    {
      id: id, camp_id: camp_id, camp_name: camp&.name, sponsor_name: sponsor&.display_name,
      support_type: support_type, description: description, quantity_detail: quantity_detail,
      delivery_date: delivery_date, status: status, decided_at: decided_at, created_at: created_at
    }
  end

  # What the sponsor sees about their own offers
  def as_sponsor_json(include_history: false)
    result = {
      id: id,
      support_type: support_type,
      description: description,
      quantity_detail: quantity_detail,
      delivery_date: delivery_date,
      status: status,
      decided_at: decided_at,
      created_at: created_at,
      updated_at: updated_at,
      camp: camp.as_sponsor_json
    }
    return result unless include_history

    result.merge(status_history: status_history_json)
  end

  private

  def status_history_json
    AuditEvent.where(entity_type: self.class.name, entity_id: id)
              .order(:created_at, :id)
              .map do |event|
      {
        action: event.action,
        outcome: event.outcome,
        status: event.details["status"] || event.details["to"], # "to" = decided by the Camp manager
        reason: event.reason,
        occurred_at: event.created_at
      }
    end
  end

  def camp_is_published_on_create
    return if camp&.status == "published"

    errors.add(:camp, "must be published")
  end

  def no_duplicate_active_offer
    return if sponsor.blank? || camp.blank? || support_type.blank?

    duplicate = self.class.where(
      sponsor_id: sponsor_id,
      camp_id: camp_id,
      support_type: support_type,
      status: %w[proposed accepted]
    ).exists?
    errors.add(:base, "An active offer of this support type already exists for this camp") if duplicate
  end
end
