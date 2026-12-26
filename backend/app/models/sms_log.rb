# FR-38 / FR-39: ONE logical message per campaign + donor (unique index), however many attempts.
#   queued → delivered (simulated) | failed (can retry) | suppressed (consent gone at send time)
#   delivered → replied (the donor answered: accepted / declined)
class SmsLog < ApplicationRecord
  STATUSES = %w[queued delivered failed suppressed replied].freeze
  RESPONSES = %w[accepted declined].freeze

  belongs_to :sms_campaign
  belongs_to :donor

  validates :status, inclusion: { in: STATUSES }
  validates :response, inclusion: { in: RESPONSES }, allow_nil: true
  validates :attempts, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :donor_id, uniqueness: { scope: :sms_campaign_id }

  scope :to_send, -> { where(status: "queued") }
  scope :failed, -> { where(status: "failed") }

  def as_api_json
    {
      id: id, sms_campaign_id: sms_campaign_id, status: status, attempts: attempts,
      last_attempt_at: last_attempt_at, response: response, responded_at: responded_at
    }
  end
end
