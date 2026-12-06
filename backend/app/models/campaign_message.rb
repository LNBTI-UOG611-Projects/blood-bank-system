class CampaignMessage < ApplicationRecord
  STATES = %w[Queued Suppressed Failed SimulatedDelivered Replied].freeze

  belongs_to :campaign
  belongs_to :donor

  validates :state, inclusion: { in: STATES }
  validates :donor_id, uniqueness: { scope: :campaign_id }
  validates :response, inclusion: { in: %w[Accepted Declined] }, allow_nil: true
end
