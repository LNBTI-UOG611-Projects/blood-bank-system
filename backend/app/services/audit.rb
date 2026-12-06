# FR-42/FR-43. Call inside the same transaction as the mutation it describes so
# both commit or both roll back (AC-20). Never pass secrets or donor detail in changes.
module Audit
  REDACT = %w[password password_digest reset_token_digest phone email].freeze

  module_function

  def record!(action:, record: nil, actor: Current.user, outcome: "success", reason: nil, changes: {})
    AuditEvent.create!(
      actor: actor,
      actor_role: actor&.role,
      institution_id: actor&.institution_id,
      action: action,
      auditable_type: record&.class&.name,
      auditable_id: record&.id,
      outcome: outcome,
      reason: reason,
      changeset: redact(changes),
      correlation_id: Current.request_id,
      created_at: Time.current
    )
  end

  # Security-relevant failures are recorded outside the failed transaction.
  def record_failure!(action:, record: nil, actor: Current.user, reason: nil)
    record!(action: action, record: record, actor: actor, outcome: "denied", reason: reason)
  rescue ActiveRecord::ActiveRecordError => e
    Rails.logger.error("[audit] could not record failure #{action}: #{e.class}")
  end

  def redact(changes)
    changes.to_h.deep_stringify_keys.each_with_object({}) do |(k, v), out|
      out[k] = REDACT.include?(k) ? "[REDACTED]" : v
    end
  end
end
