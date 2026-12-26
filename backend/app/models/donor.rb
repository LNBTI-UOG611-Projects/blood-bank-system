# FR-05, FR-37: donor master record (schema v1, table 6). Synthetic data only.
class Donor < ApplicationRecord
  SEXES = %w[male female].freeze
  BLOOD_GROUPS = %w[A+ A- B+ B- AB+ AB- O+ O-].freeze
  CONSENT_SOURCES = %w[self_registration staff_form camp_form].freeze
  STATUSES = %w[active inactive].freeze

  belongs_to :user, optional: true
  has_many :donor_deferrals, dependent: :restrict_with_error

  normalizes :full_name, with: ->(name) { name.squish }
  normalizes :phone, with: ->(phone) { phone.to_s.gsub(/\s+/, "") }

  validates :full_name, :date_of_birth, :phone, :district, presence: true
  validates :sex, inclusion: { in: SEXES }
  validates :blood_group, inclusion: { in: BLOOD_GROUPS }, allow_nil: true
  validates :consent_source, inclusion: { in: CONSENT_SOURCES }, allow_nil: true
  validates :status, inclusion: { in: STATUSES }
  validates :phone, uniqueness: true
  validates :user_id, uniqueness: true, allow_nil: true
  validate :consent_needs_time
  validate :born_in_the_past

  def as_api_json
    {
      id: id, user_id: user_id, full_name: full_name, date_of_birth: date_of_birth, sex: sex,
      blood_group: blood_group, phone: phone, district: district,
      sms_consent: sms_consent, consent_source: consent_source, consent_at: consent_at,
      do_not_contact: do_not_contact, opted_out_at: opted_out_at, status: status,
      created_at: created_at
    }
  end

  def as_technician_json
    current_deferral = donor_deferrals.active_on.order(end_date: :desc).first
    { id: id, donor_code: "DN-#{id.to_s.rjust(5, "0")}", full_name: full_name,
      blood_group: blood_group, date_of_birth: date_of_birth, district: district, status: status,
      active_deferral: current_deferral&.as_technician_json }
  end

  private

  def consent_needs_time
    errors.add(:consent_at, "is required when SMS consent is given") if sms_consent && consent_at.blank?
  end

  def born_in_the_past
    errors.add(:date_of_birth, "must be in the past") if date_of_birth.present? && date_of_birth >= Date.current
  end
end
