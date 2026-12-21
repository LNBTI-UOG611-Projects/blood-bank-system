module Audit
  SECRET_KEYS = %w[
    password password_confirmation password_digest session_version token
  ].freeze

  module_function

  def record!(actor:, action:, entity: nil, reason: nil, details: {}, outcome: "success", ip: nil)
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
      details: details.to_h.deep_stringify_keys.except(*SECRET_KEYS),
      ip_address: ip
    )
  end
end
