class User < ApplicationRecord
  # PRD §2.2: the eight roles (value stored in the database = the same text)
  ROLES = {
    donor: "donor",
    sponsor: "sponsor",
    hospital_requester: "hospital_requester",
    medical_officer: "medical_officer",
    technician: "technician",
    camp_manager: "camp_manager",
    bank_manager: "bank_manager",
    admin: "admin"
  }.freeze

  # FR-02: only donors and sponsors register themselves; staff are created by the Admin
  SELF_REGISTER_ROLES = %w[donor sponsor].freeze

  # FR-03: which kind of institution each staff role belongs to (nil = none)
  INSTITUTION_KIND_FOR_ROLE = {
    "hospital_requester" => "hospital",
    "medical_officer"    => "blood_bank",
    "technician"         => "blood_bank",
    "camp_manager"       => "blood_bank",
    "bank_manager"       => "blood_bank"
  }.freeze

  has_secure_password                           # §7.1: bcrypt hash in password_digest
  enum :role, ROLES, validate: true
  belongs_to :institution, optional: true

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true, uniqueness: true,
            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :full_name, presence: true
  validates :password, length: { minimum: 8 }, allow_nil: true

  # P3 profile: short bio + small picture stored in the database (see the migration)
  AVATAR_FORMAT = %r{\Adata:image/(jpeg|png|webp);base64,[A-Za-z0-9+/=]+\z}
  AVATAR_MAX_LENGTH = 200_000
  validates :bio, length: { maximum: 500 }
  validates :avatar, length: { maximum: AVATAR_MAX_LENGTH, message: "is too large (max 150 KB)" },
                     format: { with: AVATAR_FORMAT, message: "must be a JPEG, PNG or WebP image" },
                     allow_nil: true
  validate :institution_matches_role

  # FR-01: a disabled account loses access on its next request (step 8.5 checks this)
  def disable!
    update!(active: false, disabled_at: Time.current, session_version: session_version + 1)
  end

  # What the API may reveal about a user (never password_digest or session_version).
  # The picture is only sent when asked for (it is large), e.g. for the logged-in user.
  def as_api_json(avatar: false)
    data = {
      id: id,
      email: email,
      full_name: full_name,
      role: role,
      institution: institution && { id: institution.id, name: institution.name, kind: institution.kind },
      has_avatar: self.avatar.present?
    }
    data[:avatar] = self.avatar if avatar
    data
  end

  # The Admin's view of an account (FR-02) — still never the password or session_version
  def as_admin_json
    as_api_json.merge(active: active?, disabled_at: disabled_at, created_at: created_at)
  end

  private

  def institution_matches_role
    expected_kind = INSTITUTION_KIND_FOR_ROLE[role]

    # Nobody can be newly placed in a switched-off institution
    if institution && !institution.active? && (new_record? || institution_id_changed?)
      errors.add(:institution, "is inactive")
    end

    if expected_kind.nil? && institution.present?
      errors.add(:institution, "must be empty for #{role}")
    elsif expected_kind && institution&.kind != expected_kind
      errors.add(:institution, "must be a #{expected_kind.tr('_', ' ')} for #{role}")
    end
  end
end
