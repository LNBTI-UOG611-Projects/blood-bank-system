# FR-02: everything the Admin can do to user accounts.
# Each action changes the user AND writes its audit row in ONE transaction (AD-7, AC-20):
# both are saved, or neither is.
module Accounts
  # Admin creates any account (staff need an institution that matches their role).
  # Returns [user, temporary_password]. The password is shown to the Admin once and never stored in plain text.
  def self.create!(actor:, attrs:, ip: nil)
    password = temporary_password
    user = User.new(attrs.to_h.merge(password: password))

    User.transaction do
      user.save!
      Audit.record!(actor: actor, action: "user.created", entity: user, ip: ip,
                    details: { email: user.email, role: user.role, institution_id: user.institution_id })
    end

    [user, password]
  end

  # Change name, role or institution. A new role or institution logs the user out everywhere,
  # so their next login gets the new permissions.
  def self.update!(actor:, user:, attrs:, ip: nil)
    attrs = attrs.to_h
    if user == actor && attrs.key?(:role) && attrs[:role].to_s != user.role
      raise ServiceError.new("You cannot change your own role", field: :role)
    end

    User.transaction do
      user.assign_attributes(attrs)
      scope_changed = user.role_changed? || user.institution_id_changed?
      user.session_version += 1 if scope_changed
      user.save!

      changes = Audit.changes_for(user, :full_name, :role, :institution_id)
      if changes.any?
        Audit.record!(actor: actor, action: scope_changed ? "user.role_changed" : "user.updated",
                      entity: user, details: changes, ip: ip)
      end
    end

    user
  end

  # Disable: the user is logged out at once and cannot log in again (FR-01). A reason is required.
  def self.disable!(actor:, user:, reason:, ip: nil)
    raise ServiceError.new("You cannot disable your own account", field: :base) if user == actor
    raise ServiceError.new("Please give a reason", field: :reason) if reason.blank?
    raise ServiceError.new("This account is already disabled", field: :base) unless user.active?

    User.transaction do
      user.disable!
      Audit.record!(actor: actor, action: "user.disabled", entity: user, reason: reason, ip: ip)
    end

    user
  end

  def self.enable!(actor:, user:, ip: nil)
    raise ServiceError.new("This account is already active", field: :base) if user.active?

    User.transaction do
      user.update!(active: true, disabled_at: nil)
      Audit.record!(actor: actor, action: "user.enabled", entity: user, ip: ip)
    end

    user
  end

  # Interpretation 3 (ARCHITECTURE §4): a NEW one-time password is made and shown once.
  # The old password is never revealed (AC-01), and every existing login is cancelled.
  def self.reset_password!(actor:, user:, ip: nil)
    password = temporary_password

    User.transaction do
      user.password = password
      user.session_version += 1
      user.save!
      Audit.record!(actor: actor, action: "user.password_reset", entity: user, ip: ip)
    end

    password
  end

  # e.g. "Bb-7fKq2mXr9T" — no look-alike characters (0/O, 1/l/I), easy to read out
  def self.temporary_password
    "Bb-#{SecureRandom.base58(10)}"
  end
end
