class AuditEvent < ApplicationRecord
  OUTCOMES = %w[success failure denied].freeze

  belongs_to :actor, class_name: "User", optional: true

  validates :action, presence: true
  validates :outcome, inclusion: { in: OUTCOMES }

  def readonly?
    persisted?
  end
end
