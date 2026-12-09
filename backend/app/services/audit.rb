# AD-7 / FR-42: the ONE way to write to the audit log.
#
#   Audit.record!(actor: current_user, action: "user.disabled", entity: user, reason: "Left the bank")
#
# Call it INSIDE the same transaction as the change it describes (AC-20):
# if the audit row cannot be saved, the change is rolled back too.
module Audit
  # Never stored, even if someone passes them by mistake (FR-43: redact secrets)
  SECRET_KEYS = %w[password password_confirmation password_digest session_version token temporary_password].freeze

  def self.record!(actor:, action:, entity: nil, reason: nil, details: {}, outcome: "success", ip: nil)
    AuditEvent.create!(
      actor: actor,
      actor_email: actor&.email,
      actor_role: actor&.role,
      actor_institution_id: actor&.institution_id,
      action: action,
      entity_type: entity&.class&.name,
      entity_id: entity&.id,
      outcome: outcome,
      reason: reason.presence,
      details: redact(details),
      ip_address: ip
    )
  end

  # The fields that just changed on a record, as { "role" => { "from" => "donor", "to" => "admin" } }
  def self.changes_for(record, *fields)
    record.saved_changes.slice(*fields.map(&:to_s)).transform_values do |(from, to)|
      { "from" => from, "to" => to }
    end
  end

  def self.redact(details)
    details.to_h.deep_stringify_keys.except(*SECRET_KEYS)
  end
end
