# FR-36–FR-39. Simulated messaging only.
class Campaign < ApplicationRecord
  belongs_to :blood_bank, class_name: "Institution"
  belongs_to :camp, optional: true
  belongs_to :rule_set, optional: true
  belongs_to :created_by, class_name: "User"
  belongs_to :confirmed_by, class_name: "User", optional: true
  has_many :campaign_messages, dependent: :restrict_with_exception

  validates :name, :template, presence: true
  validates :kind, inclusion: { in: %w[callup camp_notice] }
  validates :status, inclusion: { in: %w[Draft Confirmed Sent] }
  validate :template_is_safe

  # Messages contain no screening, diagnosis, or patient detail (FR-39).
  UNSAFE = /\b(screen(ing)?|test result|positive|negative|hiv|hepatitis|diagnos\w*|patient)\b/i

  private

  def template_is_safe
    errors.add(:template, "must not mention screening, diagnosis, or patients") if template.to_s.match?(UNSAFE)
  end
end
