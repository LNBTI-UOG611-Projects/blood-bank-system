# FR-25–FR-30, PRD §5.3.
class HospitalRequest < ApplicationRecord
  include Bbms::Vocabulary
  include HasStateMachine

  TRANSITIONS = {
    "Submitted" => %w[UnderReview Cancelled Rejected],
    "UnderReview" => %w[WaitingForStock PartiallyReserved Reserved Rejected Cancelled],
    "WaitingForStock" => %w[PartiallyReserved Reserved Rejected CancellationRequested],
    "PartiallyReserved" => %w[Reserved PartiallyIssued CancellationRequested WaitingForStock],
    "Reserved" => %w[PartiallyIssued Fulfilled CancellationRequested PartiallyReserved WaitingForStock],
    "PartiallyIssued" => %w[PartiallyIssued Fulfilled CancellationRequested],
    "CancellationRequested" => %w[Cancelled ClosedPartiallyFulfilled],
    "Cancelled" => [],
    "Rejected" => [],
    "Fulfilled" => [],
    "ClosedPartiallyFulfilled" => []
  }.freeze

  OPEN_STATES = %w[Submitted UnderReview WaitingForStock PartiallyReserved Reserved PartiallyIssued CancellationRequested].freeze

  # FR-04: reject anything that looks like a patient identifier in free text.
  PATIENT_PATTERN = /\b(patient|pt\.?|mr\.?|mrs\.?|ms\.?|nic|bht|name)\b|\b\d{9}[vVxX]\b|\b\d{12}\b/i

  has_state_machine :state, transitions: TRANSITIONS

  belongs_to :hospital, class_name: "Institution"
  belongs_to :blood_bank, class_name: "Institution"
  belongs_to :requester, class_name: "User"
  has_many :reservations, dependent: :restrict_with_exception
  has_many :issues, dependent: :restrict_with_exception

  validates :blood_group, inclusion: { in: BLOOD_GROUPS }
  validates :component, inclusion: { in: COMPONENTS }
  validates :urgency, inclusion: { in: URGENCIES }
  validates :quantity_requested, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 50 }
  validates :note, length: { maximum: 500 }
  validates :reference_code, length: { maximum: 40 }
  validate :no_patient_identity
  validate :bank_serves_hospital, on: :create

  scope :open, -> { where(state: OPEN_STATES) }

  # FR-28: High before Standard; FIFO by tier-entry time, then immutable ID.
  scope :queue_order, lambda {
    order(Arel.sql("CASE urgency WHEN 'High' THEN 0 ELSE 1 END"), :tier_entered_at, :id)
  }

  def active_reserved_quantity = reservations.active.count
  def remaining_quantity = quantity_requested - quantity_issued - active_reserved_quantity

  # PRD §5.3 invariant.
  def assert_quantity_invariant!
    raise Bbms::QuantityInvariant if quantity_issued + active_reserved_quantity > quantity_requested
  end

  # Allocation state derived from quantities, for non-terminal requests.
  def allocation_state
    reserved = active_reserved_quantity
    if quantity_issued >= quantity_requested then "Fulfilled"
    elsif quantity_issued.positive? then "PartiallyIssued"
    elsif reserved >= quantity_requested then "Reserved"
    elsif reserved.positive? then "PartiallyReserved"
    else "WaitingForStock"
    end
  end

  private

  def no_patient_identity
    [[:note, note], [:reference_code, reference_code]].each do |field, value|
      next if value.blank?
      errors.add(field, "must not contain patient names or identifiers") if value.match?(PATIENT_PATTERN)
    end
  end

  def bank_serves_hospital
    return if hospital_id.nil? || blood_bank_id.nil?
    unless ServiceLink.active.exists?(hospital_id: hospital_id, blood_bank_id: blood_bank_id)
      errors.add(:blood_bank, "is not assigned to serve this hospital")
    end
  end
end
