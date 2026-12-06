# FR-11/FR-12, PRD §5.4. Non-payment support only.
class SponsorshipOffer < ApplicationRecord
  include HasStateMachine

  TRANSITIONS = {
    "Proposed" => %w[Accepted Declined Withdrawn],
    "Accepted" => %w[Fulfilled Withdrawn],
    "Declined" => [],
    "Withdrawn" => [],
    "Fulfilled" => []
  }.freeze

  has_state_machine :status, transitions: TRANSITIONS

  belongs_to :sponsor
  belongs_to :camp

  validates :description, presence: true, length: { maximum: 2000 }
  validate :no_payment_language

  private

  # V1 records no payment amount or transaction (FR-12).
  def no_payment_language
    text = [description, quantity_detail, delivery_detail].compact.join(" ")
    if text.match?(/\b(LKR|Rs\.?|rupees?|\$|USD|payment|cash)\b/i)
      errors.add(:base, "Sponsorship offers record non-monetary support only. Remove payment amounts.")
    end
  end
end
