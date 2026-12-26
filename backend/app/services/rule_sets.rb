# FR-45: the Admin keeps versions of the synthetic rules. Every change is audited (AC-28).
#   draft → (edit as often as needed) → activate (the old active one becomes retired)
# Active and retired versions are history: they never change, so old blood units keep the
# exact version that set their expiry.
module RuleSets
  module_function

  # A new draft, copied from another version (default: the active one)
  def create_draft!(actor:, label:, from: nil, settings: nil, ip: nil)
    source = from || RuleSet.active_set
    RuleSet.transaction do
      version = RuleSet.next_version # the unique index on version stops two admins taking the same number
      rule_set = RuleSet.create!(
        version: version, label: label.to_s.presence || "Synthetic rules v#{version}",
        settings: settings ? RuleSet.clean_settings(settings) : RuleSet::DEFAULT_SETTINGS.deep_merge(source&.settings || {}),
        status: "draft", created_by: actor.id
      )
      Audit.record!(actor: actor, action: "rule_set.created", entity: rule_set, ip: ip,
                    details: { version: rule_set.version, copied_from: source&.version })
      rule_set
    end
  end

  def update_draft!(actor:, rule_set:, attrs:, ip: nil)
    RuleSet.transaction do
      rule_set.lock!
      raise ServiceError.new("Only a draft can be edited. Make a new draft instead.", field: :status) unless rule_set.draft?

      rule_set.label = attrs[:label] if attrs.key?(:label)
      rule_set.settings = RuleSet.clean_settings(attrs[:settings]) if attrs.key?(:settings)
      changed = rule_set.changed
      rule_set.save!
      Audit.record!(actor: actor, action: "rule_set.updated", entity: rule_set, ip: ip,
                    details: { version: rule_set.version, fields: changed - %w[updated_at] })
      rule_set
    end
  end

  # Only ONE version is active (a unique index makes sure). The previous one is retired.
  def activate!(actor:, rule_set:, reason:, ip: nil)
    raise ServiceError.new("Give a reason (at least 5 characters)", field: :reason) if reason.to_s.strip.length < 5

    RuleSet.transaction do
      previous = RuleSet.lock.find_by(status: "active")
      rule_set.lock!
      raise ServiceError.new("Only a draft can be activated", field: :status) unless rule_set.draft?

      previous&.update!(status: "retired")
      rule_set.update!(status: "active", activated_by: actor.id, activated_at: Time.current)
      Audit.record!(actor: actor, action: "rule_set.activated", entity: rule_set, reason: reason.strip, ip: ip,
                    details: { version: { from: previous&.version, to: rule_set.version } })
      rule_set
    end
  end

  # A draft was never used by any record, so it may be thrown away (the audit log keeps the trace)
  def discard_draft!(actor:, rule_set:, ip: nil)
    RuleSet.transaction do
      rule_set.lock!
      raise ServiceError.new("Only a draft can be deleted", field: :status) unless rule_set.draft?

      Audit.record!(actor: actor, action: "rule_set.draft_deleted", entity: rule_set, ip: ip,
                    details: { version: rule_set.version, label: rule_set.label })
      rule_set.destroy!
    end
  end
end
