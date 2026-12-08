# One row in the audit log (FR-42). Create rows with Audit.record!, never directly.
class AuditEvent < ApplicationRecord
  OUTCOMES = %w[success failure denied].freeze

  belongs_to :actor, class_name: "User", optional: true

  validates :action, presence: true
  validates :outcome, inclusion: { in: OUTCOMES }

  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  # FR-43: once saved, a row can never be edited or deleted
  # (Rails refuses here; the database trigger refuses too).
  def readonly?
    persisted?
  end

  def as_api_json
    {
      id: id,
      created_at: created_at,
      action: action,
      outcome: outcome,
      actor: actor_id && { id: actor_id, email: actor_email, role: actor_role },
      entity: entity_type && { type: entity_type, id: entity_id },
      reason: reason,
      details: details,
      ip_address: ip_address
    }
  end
end
