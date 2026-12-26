# FR-25 – FR-30: a hospital's request for units (schema v1, table 15). NO patient identity (FR-04).
#
# Shared rules every role must use:
#   BloodRequest.queue_order        # High first, then tier entry time, then id (FR-28)
#   request.quantity_remaining      # requested - reserved - issued (FR-26)
#   request.allocation_status       # the status that matches the counters after a reserve / release / issue
class BloodRequest < ApplicationRecord
  STATUSES = %w[submitted under_review waiting_for_stock partially_reserved reserved partially_issued
                fulfilled rejected cancellation_requested cancelled closed_partially_fulfilled].freeze
  TERMINAL = %w[fulfilled rejected cancelled closed_partially_fulfilled].freeze
  # Still in the technician's queue (and the manager may change their priority, FR-29)
  QUEUE_STATUSES = %w[submitted under_review waiting_for_stock partially_reserved reserved partially_issued].freeze
  URGENCIES = %w[high standard].freeze

  # A reference code is NOT a patient id: letters, digits and dashes only, and nothing shaped like
  # a Sri Lankan NIC (9 digits + V/X, or 12 digits) — PRD FR-04 / §7.2.
  REFERENCE_FORMAT = /\A[A-Za-z0-9-]{1,30}\z/
  ID_LIKE = /\d{9}[VvXx]|\d{12}/

  belongs_to :hospital,   class_name: "Institution"
  belongs_to :blood_bank, class_name: "Institution"
  belongs_to :requester,  class_name: "User", foreign_key: :requested_by
  has_many :reservations, dependent: :restrict_with_error
  has_many :blood_issues, dependent: :restrict_with_error

  before_validation { self.tier_entered_at ||= Time.current }

  validates :blood_group, inclusion: { in: BloodTypes::GROUPS }
  validates :component_type, inclusion: { in: BloodTypes::COMPONENTS }
  validates :urgency, inclusion: { in: URGENCIES }
  validates :status, inclusion: { in: STATUSES }
  validates :quantity_requested, numericality: { only_integer: true, greater_than: 0 }
  validates :quantity_reserved, :quantity_issued, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :reference_code, format: { with: REFERENCE_FORMAT, message: "may use only letters, digits and dashes" }, allow_blank: true
  validate :quantity_invariant
  validate :reference_is_not_an_id
  validate :institutions_are_linked, on: :create

  scope :for_bank,     ->(bank_id) { where(blood_bank_id: bank_id) }
  scope :for_hospital, ->(hospital_id) { where(hospital_id: hospital_id) }
  scope :in_queue,     -> { where(status: QUEUE_STATUSES) }
  scope :queue_order,  -> { order(Arel.sql("CASE blood_requests.urgency WHEN 'high' THEN 0 ELSE 1 END"), :tier_entered_at, :id) }

  def terminal?          = TERMINAL.include?(status)
  def in_queue?          = QUEUE_STATUSES.include?(status)
  def quantity_remaining = quantity_requested - quantity_reserved - quantity_issued

  # PRD §5.3: the status that matches the counters. Call it after you change quantity_reserved
  # or quantity_issued, inside the same transaction. A terminal request never changes.
  def allocation_status
    return status if terminal?
    return "fulfilled" if quantity_issued >= quantity_requested

    if status == "cancellation_requested"
      return "cancellation_requested" if quantity_reserved.positive?

      return quantity_issued.positive? ? "closed_partially_fulfilled" : "cancelled"
    end

    if quantity_issued.positive? then "partially_issued"
    elsif quantity_reserved.zero? then "waiting_for_stock"
    elsif quantity_reserved == quantity_requested then "reserved"
    else "partially_reserved"
    end
  end

  def as_technician_json
    { id: id, hospital: { id: hospital.id, name: hospital.name }, blood_group: blood_group,
      component_type: component_type, quantity_requested: quantity_requested,
      quantity_reserved: quantity_reserved, quantity_issued: quantity_issued,
      quantity_remaining: quantity_remaining, urgency: urgency, status: status,
      needed_by: needed_by, ward: ward, reference_code: reference_code,
      active_reservations: reservations.active.includes(:blood_unit).map(&:as_technician_json) }
  end

  private

  def quantity_invariant
    return unless quantity_requested && quantity_reserved && quantity_issued

    errors.add(:base, "Reserved + issued cannot be more than requested") if quantity_reserved + quantity_issued > quantity_requested
  end

  def reference_is_not_an_id
    errors.add(:reference_code, "looks like a personal ID — do not enter patient identifiers") if reference_code.to_s.match?(ID_LIKE)
  end

  # FR-25: a hospital may only ask a blood bank it is linked to
  def institutions_are_linked
    return if hospital_id.blank? || blood_bank_id.blank?

    linked = HospitalBankLink.active.exists?(hospital_id: hospital_id, blood_bank_id: blood_bank_id)
    errors.add(:blood_bank, "is not linked to this hospital") unless linked
  end
end
