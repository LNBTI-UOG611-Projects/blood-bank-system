class Donor < ApplicationRecord
  include Bbms::Vocabulary

  belongs_to :user, optional: true
  belongs_to :home_bank, class_name: "Institution", optional: true
  has_many :donations, dependent: :restrict_with_exception
  has_many :camp_registrations, dependent: :destroy
  has_many :campaign_messages, dependent: :restrict_with_exception
  has_many :deferrals, dependent: :destroy

  validates :display_name, presence: true
  validates :blood_group, inclusion: { in: BLOOD_GROUPS }, allow_nil: true
  validates :communication_preference, inclusion: { in: %w[sms none] }

  # FR-05: current contactability, rechecked immediately before every send attempt.
  def contactable?
    communication_preference == "sms" && !do_not_contact && phone.present?
  end

  def active_deferral?(on: Date.current)
    deferrals.where("starts_on <= ? AND (ends_on IS NULL OR ends_on >= ?)", on, on).exists?
  end

  # Why this donor must not receive a call-up, or nil.
  def suppression_reason
    return "Opted out / do not contact" if do_not_contact || communication_preference == "none"
    return "No contact number" if phone.blank?
    return "Call-up suppressed" if callup_suppressed
    return "Active recorded deferral" if active_deferral?
    nil
  end

  def last_donation_at
    donations.maximum(:collected_at)
  end
end
