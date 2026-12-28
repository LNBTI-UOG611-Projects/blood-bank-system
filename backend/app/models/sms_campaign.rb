# FR-38: one simulated SMS campaign (schema v1, table 18). Never a real SMS (PRD glossary).
#   call_up     – Medical Officer, for a blood group (needs the rule set that chose the candidates)
#   camp_notice – Camp manager, for a published camp (built by the camp manager feature)
# Shared model: the camp manager feature adds its own code in its own files.
class SmsCampaign < ApplicationRecord
  TYPES = %w[camp_notice call_up].freeze
  STATUSES = %w[draft approved sending completed cancelled].freeze
  MAX_LENGTH = 320 # two SMS parts

  # FR-39: messages carry no screening, diagnosis or patient detail. A simple whole-word check for the prototype.
  # ("O negative" is fine: blood group words are not on the list.)
  BLOCKED_WORDS = %w[diagnosis diagnosed hiv hepatitis syphilis malaria screening reactive patient disease infection].freeze

  belongs_to :blood_bank, class_name: "Institution"
  belongs_to :camp, class_name: "BloodCamp", optional: true
  belongs_to :rule_set, optional: true
  belongs_to :creator,  class_name: "User", foreign_key: :created_by
  belongs_to :approver, class_name: "User", foreign_key: :approved_by, optional: true
  has_many :sms_logs, dependent: :restrict_with_error

  validates :campaign_type, inclusion: { in: TYPES }
  validates :status, inclusion: { in: STATUSES }
  validates :blood_group, inclusion: { in: BloodTypes::GROUPS }, if: -> { campaign_type == "call_up" }
  validates :rule_set, presence: true, if: -> { campaign_type == "call_up" }
  validates :camp, presence: true, if: -> { campaign_type == "camp_notice" }
  validates :blood_group, absence: true, if: -> { campaign_type == "camp_notice" }
  validates :message_template, presence: true, length: { maximum: MAX_LENGTH }
  validates :target_count, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate :no_sensitive_words

  scope :call_ups, -> { where(campaign_type: "call_up") }
  scope :for_bank, ->(bank_id) { where(blood_bank_id: bank_id) }
  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  # The schema has no name column: the label is made from the group and the month ("O− call-up · Dec 2026")
  def label
    return "Camp notice · #{camp&.name}" if campaign_type == "camp_notice"

    "#{blood_group&.tr('-', '−')} call-up · #{created_at&.in_time_zone&.strftime('%b %Y')}"
  end

  # Camp notice JSON (camp manager and donor screens)
  def as_api_json
    {
      id: id, campaign_type: campaign_type, camp_id: camp_id, camp_name: camp&.name,
      district: district, message_template: message_template, target_count: target_count,
      status: status, created_at: created_at
    }
  end

  private

  def no_sensitive_words
    words = message_template.to_s.downcase.scan(/[a-z]+/)
    found = BLOCKED_WORDS & words
    errors.add(:message_template, "must not mention screening, diagnosis or patient details (found: #{found.join(', ')})") if found.any?
  end
end
