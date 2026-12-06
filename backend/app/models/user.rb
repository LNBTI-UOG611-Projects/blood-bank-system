class User < ApplicationRecord
  include Bbms::Vocabulary

  has_secure_password
  belongs_to :institution, optional: true
  has_one :donor, dependent: :restrict_with_exception
  has_one :sponsor, dependent: :restrict_with_exception

  normalizes :email, with: ->(e) { e.strip.downcase }

  validates :email, presence: true, uniqueness: { case_sensitive: false }, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :full_name, presence: true
  validates :role, inclusion: { in: ROLES }
  validates :password, length: { minimum: 8 }, allow_nil: true
  validate :institution_matches_role

  scope :active, -> { where(active: true) }

  ROLES.each { |r| define_method(:"#{r}?") { role == r } }

  def bank_staff? = BANK_ROLES.include?(role)
  def hospital_staff? = HOSPITAL_ROLES.include?(role)

  # Institution the account is scoped to (FR-03).
  def blood_bank_id = bank_staff? ? institution_id : nil
  def hospital_id = hospital_staff? ? institution_id : nil

  def disable!(actor:)
    update!(active: false, disabled_at: Time.current, session_version: session_version + 1)
  end

  def revoke_sessions!
    increment!(:session_version)
  end

  private

  def institution_matches_role
    if bank_staff?
      errors.add(:institution, "must be a blood bank for this role") unless institution&.blood_bank?
    elsif hospital_staff?
      errors.add(:institution, "must be a hospital for this role") unless institution&.hospital?
    elsif institution_id.present?
      errors.add(:institution, "is not used for this role")
    end
  end
end
