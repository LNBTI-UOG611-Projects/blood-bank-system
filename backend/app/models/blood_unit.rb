# FR-15–FR-22, PRD §5.1–5.2.
class BloodUnit < ApplicationRecord
  include Bbms::Vocabulary
  include HasStateMachine

  TRANSITIONS = {
    "PendingScreening" => %w[Available Quarantined Discarded Expired],
    "Quarantined" => %w[PendingScreening Discarded Expired],
    "Available" => %w[Reserved Quarantined Discarded Expired InTransit],
    "Reserved" => %w[Issued Available Quarantined Discarded Expired],
    "InTransit" => %w[Available Quarantined Discarded Expired],
    "Issued" => [],
    "Discarded" => [],
    "Expired" => []
  }.freeze

  TERMINAL = %w[Issued Discarded Expired].freeze

  has_state_machine :state, transitions: TRANSITIONS

  belongs_to :blood_bank, class_name: "Institution"
  belongs_to :donation
  belongs_to :screening_event, optional: true
  belongs_to :rule_set, optional: true
  belongs_to :created_by, class_name: "User"
  has_many :reservations, dependent: :restrict_with_exception
  has_many :issues, dependent: :restrict_with_exception

  validates :unit_code, presence: true, uniqueness: true
  validates :blood_group, inclusion: { in: BLOOD_GROUPS }
  validates :component, inclusion: { in: COMPONENTS }
  validates :volume_ml, numericality: { only_integer: true, greater_than: 0 }
  validates :collected_at, :location, presence: true
  validate :expiry_after_collection

  # The single availability predicate (PRD §5.1 rule 5) shared by stock counts,
  # dashboards, candidate lists, reservation and issue.
  scope :available, lambda { |at = Time.current|
    joins(:screening_event)
      .where(state: "Available")
      .where(screening_events: { status: "Passed" })
      .where.not(rule_set_id: nil)
      .where("blood_units.expires_at > ?", at)
      .where.not(id: Reservation.active.select(:blood_unit_id))
  }

  # FEFO within a human-selected candidate set (FR-19): expiry, then stable ID.
  scope :fefo, -> { order(:expires_at, :unit_code) }

  def expired?(at = Time.current) = expires_at.present? && at >= expires_at

  # Reasons this unit cannot be reserved/issued right now — shown to staff (PRD §9).
  def block_reasons(at = Time.current, allow_reserved: false)
    reasons = []
    reasons << "screening is #{screening_event&.status || 'missing'}" unless screening_event&.status == "Passed"
    reasons << "no synthetic rule set supplied expiry" if rule_set_id.nil? || expires_at.nil?
    reasons << "unit is expired" if expired?(at)
    allowed_states = allow_reserved ? %w[Reserved] : %w[Available]
    reasons << "state is #{state}" unless allowed_states.include?(state)
    reasons
  end

  private

  def expiry_after_collection
    errors.add(:expires_at, "must be after collection") if expires_at && collected_at && expires_at <= collected_at
  end
end
