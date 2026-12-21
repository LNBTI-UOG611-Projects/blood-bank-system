class User < ApplicationRecord
  ROLES = %w[
    donor sponsor hospital_requester medical_officer technician
    camp_manager bank_manager admin
  ].freeze

  INSTITUTION_KIND_FOR_ROLE = {
    "hospital_requester" => "hospital",
    "medical_officer" => "blood_bank",
    "technician" => "blood_bank",
    "camp_manager" => "blood_bank",
    "bank_manager" => "blood_bank"
  }.freeze

  has_secure_password

  belongs_to :institution, optional: true
  has_one :sponsor, dependent: :restrict_with_error
  has_many :requested_blood_requests,
           class_name: "BloodRequest",
           foreign_key: :requested_by,
           dependent: :restrict_with_error
  has_many :audit_events,
           foreign_key: :actor_id,
           dependent: :restrict_with_error

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email,
            presence: true,
            uniqueness: true,
            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :full_name, presence: true
  validates :role, inclusion: { in: ROLES }
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :bio, length: { maximum: 500 }, allow_nil: true

  validate :institution_matches_role

  scope :active, -> { where(active: true) }

  def hospital_requester?
    role == "hospital_requester"
  end

  def technician?
    role == "technician"
  end

  def sponsor?
    role == "sponsor"
  end

  def disable!
    update!(active: false, disabled_at: Time.current, session_version: session_version + 1)
  end

  def as_api_json
    {
      id: id,
      email: email,
      full_name: full_name,
      role: role,
      active: active,
      institution: institution&.as_api_json
    }
  end

  private

  def institution_matches_role
    required_kind = INSTITUTION_KIND_FOR_ROLE[role]

    if required_kind.nil?
      errors.add(:institution, "must be empty for this role") if institution.present?
      return
    end

    return if institution&.kind == required_kind

    errors.add(:institution, "must be a #{required_kind.tr('_', ' ')} for this role")
  end
end
