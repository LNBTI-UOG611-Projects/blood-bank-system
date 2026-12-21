# FR-36, FR-37: a simulated SMS campaign (schema v1, table 18). Camp managers use "camp_notice".
class SmsCampaign < ApplicationRecord
  TYPES = %w[camp_notice call_up].freeze
  STATUSES = %w[draft approved sending completed cancelled].freeze

  belongs_to :blood_bank, class_name: "Institution"
  belongs_to :camp, class_name: "BloodCamp", optional: true
  belongs_to :creator, class_name: "User", foreign_key: :created_by
  belongs_to :approver, class_name: "User", foreign_key: :approved_by, optional: true
  has_many :sms_logs, dependent: :restrict_with_error

  validates :message_template, presence: true
  validates :campaign_type, inclusion: { in: TYPES }
  validates :status, inclusion: { in: STATUSES }
  validates :target_count, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validate :camp_notice_fields

  scope :for_bank, ->(bank_id) { where(blood_bank_id: bank_id) }
  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  def as_api_json
    {
      id: id, campaign_type: campaign_type, camp_id: camp_id, camp_name: camp&.name,
      district: district, message_template: message_template, target_count: target_count,
      status: status, created_at: created_at
    }
  end

  private

  # Same rule as the DB CHECK, with a clear message
  def camp_notice_fields
    return unless campaign_type == "camp_notice"

    errors.add(:camp, "is required for a camp notice") if camp_id.blank?
    errors.add(:blood_group, "must be empty for a camp notice") if blood_group.present?
  end
end