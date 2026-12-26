# FR-02: everything the Admin can do to blood banks, hospitals and their links.
# Same pattern as Accounts: change + audit row in ONE transaction (AD-7, AC-20).
module Institutions
  def self.create!(actor:, attrs:, ip: nil)
    institution = Institution.new(attrs.to_h)

    Institution.transaction do
      institution.save!
      Audit.record!(actor: actor, action: "institution.created", entity: institution, ip: ip,
                    details: { name: institution.name, kind: institution.kind })
    end

    institution
  end

  def self.update!(actor:, institution:, attrs:, ip: nil)
    Institution.transaction do
      institution.update!(attrs.to_h)
      changes = Audit.changes_for(institution, :name, :district, :phone, :bank_type)
      Audit.record!(actor: actor, action: "institution.updated", entity: institution, details: changes, ip: ip) if changes.any?
    end

    institution
  end

  # Safety: an institution with active staff cannot be switched off (they would be stranded).
  def self.deactivate!(actor:, institution:, reason:, ip: nil)
    raise ServiceError.new("Please give a reason", field: :reason) if reason.blank?
    raise ServiceError.new("This institution is already inactive") unless institution.active?

    staff = institution.users.where(active: true).count
    if staff.positive?
      raise ServiceError.new("#{staff} active staff account(s) still belong here. Disable or move them first.")
    end

    Institution.transaction do
      institution.update!(active: false)
      Audit.record!(actor: actor, action: "institution.deactivated", entity: institution, reason: reason, ip: ip)
    end

    institution
  end

  def self.activate!(actor:, institution:, ip: nil)
    raise ServiceError.new("This institution is already active") if institution.active?

    Institution.transaction do
      institution.update!(active: true)
      Audit.record!(actor: actor, action: "institution.activated", entity: institution, ip: ip)
    end

    institution
  end

  # Link a hospital to a blood bank. Re-linking a switched-off pair switches it back on.
  def self.link!(actor:, hospital_id:, blood_bank_id:, ip: nil)
    link = HospitalBankLink.find_or_initialize_by(hospital_id: hospital_id, blood_bank_id: blood_bank_id)
    raise ServiceError.new("These two are already linked") if link.persisted? && link.active?

    [link.hospital, link.blood_bank].compact.each do |inst|
      raise ServiceError.new("#{inst.name} is inactive") unless inst.active?
    end

    HospitalBankLink.transaction do
      link.active = true
      link.save!
      Audit.record!(actor: actor, action: "link.created", entity: link, ip: ip,
                    details: { hospital_id: link.hospital_id, blood_bank_id: link.blood_bank_id })
    end

    link
  end

  def self.unlink!(actor:, link:, reason:, ip: nil)
    raise ServiceError.new("Please give a reason", field: :reason) if reason.blank?
    raise ServiceError.new("This link is already removed") unless link.active?

    HospitalBankLink.transaction do
      link.update!(active: false)
      Audit.record!(actor: actor, action: "link.removed", entity: link, reason: reason, ip: ip,
                    details: { hospital_id: link.hospital_id, blood_bank_id: link.blood_bank_id })
    end

    link
  end
end
