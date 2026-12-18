# P3: a user changing their OWN profile or password (any role).
# Same pattern as Accounts: the change + its audit row in ONE transaction (AD-7, AC-20).
module Profiles
  # Name, bio and picture only. Email, role and institution are managed by the Admin.
  def self.update!(user:, attrs:, ip: nil)
    attrs = attrs.to_h
    attrs["bio"] = attrs["bio"].to_s.strip.presence if attrs.key?("bio")
    attrs["avatar"] = attrs["avatar"].presence if attrs.key?("avatar") # "" = remove the picture

    User.transaction do
      user.update!(attrs)
      changes = Audit.changes_for(user, :full_name, :bio)
      changes["avatar"] = user.avatar ? "updated" : "removed" if user.saved_change_to_avatar? # never the image itself
      Audit.record!(actor: user, action: "profile.updated", entity: user, details: changes, ip: ip) if changes.any?
    end
    user
  end

  # Needs the current password. Every OTHER login (other browsers, phones) is logged out.
  def self.change_password!(user:, current_password:, password:, password_confirmation:, ip: nil)
    unless user.authenticate(current_password.to_s)
      raise ServiceError.new("Current password is incorrect", field: :current_password)
    end
    if password.to_s == current_password.to_s
      raise ServiceError.new("The new password must be different from the current one", field: :password)
    end

    User.transaction do
      user.password = password
      user.password_confirmation = password_confirmation
      user.session_version += 1
      user.save!
      Audit.record!(actor: user, action: "user.password_changed", entity: user, ip: ip)
    end
    user
  end
end
