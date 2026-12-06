# FR-08/FR-09. Draft → PendingApproval → Published → Completed | Cancelled.
class Camp < ApplicationRecord
  include HasStateMachine

  TRANSITIONS = {
    "Draft" => %w[PendingApproval Cancelled],
    "PendingApproval" => %w[Published Draft Cancelled],
    # A material change to a Published camp sends it back for approval.
    "Published" => %w[PendingApproval Completed Cancelled],
    "Completed" => [],
    "Cancelled" => []
  }.freeze

  # Fields whose change after approval requires renewed approval (FR-09).
  MATERIAL_FIELDS = %w[name starts_at ends_at location capacity].freeze

  has_state_machine :status, transitions: TRANSITIONS

  belongs_to :blood_bank, class_name: "Institution"
  belongs_to :created_by, class_name: "User"
  belongs_to :approved_by, class_name: "User", optional: true
  has_many :camp_registrations, dependent: :destroy
  has_many :sponsorship_offers, dependent: :restrict_with_exception
  has_many :donations, dependent: :nullify

  validates :name, :location, :starts_at, :ends_at, presence: true
  validates :capacity, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validate :ends_after_start

  scope :published, -> { where(status: "Published") }

  def full?
    capacity.present? && camp_registrations.where.not(status: "Cancelled").count >= capacity
  end

  private

  def ends_after_start
    errors.add(:ends_at, "must be after the start time") if starts_at && ends_at && ends_at <= starts_at
  end
end
