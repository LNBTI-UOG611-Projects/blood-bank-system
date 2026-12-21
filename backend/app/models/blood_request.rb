class BloodRequest < ApplicationRecord
  STATUSES = %w[
    submitted under_review waiting_for_stock partially_reserved reserved
    partially_issued fulfilled rejected cancellation_requested cancelled
    closed_partially_fulfilled
  ].freeze
  TERMINAL_STATUSES = %w[fulfilled rejected cancelled closed_partially_fulfilled].freeze
  QUEUE_STATUSES = %w[
    submitted under_review waiting_for_stock partially_reserved reserved partially_issued
  ].freeze
  URGENCIES = %w[high standard].freeze
  REFERENCE_FORMAT = /\A[A-Za-z0-9-]{1,30}\z/
  ID_LIKE = /\d{9}[VvXx]|\d{12}/
  IDENTIFYING_TEXT = /\b(patient|national\s+id|passport|nic)\b/i

  belongs_to :hospital, class_name: "Institution"
  belongs_to :blood_bank, class_name: "Institution"
  belongs_to :requester, class_name: "User", foreign_key: :requested_by
  has_many :reservations, dependent: :restrict_with_error
  has_many :blood_issues, dependent: :restrict_with_error

  before_validation { self.tier_entered_at ||= Time.current }

  validates :blood_group, inclusion: { in: BloodTypes::GROUPS }
  validates :component_type, inclusion: { in: BloodTypes::COMPONENTS }
  validates :urgency, inclusion: { in: URGENCIES }
  validates :status, inclusion: { in: STATUSES }
  validates :ward, :needed_by, presence: true
  validates :quantity_requested,
            numericality: { only_integer: true, greater_than: 0 }
  validates :quantity_reserved,
            :quantity_issued,
            numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :reference_code,
            format: {
              with: REFERENCE_FORMAT,
              message: "may use only letters, digits and dashes"
            },
            allow_blank: true

  validate :quantity_invariant
  validate :reference_is_not_an_id
  validate :note_has_no_identifying_text
  validate :institutions_are_linked, on: :create
  validate :needed_by_is_in_future, on: :create

  scope :for_hospital, ->(hospital_id) { where(hospital_id: hospital_id) }
  scope :for_bank, ->(bank_id) { where(blood_bank_id: bank_id) }
  scope :in_queue, -> { where(status: QUEUE_STATUSES) }
  scope :queue_order, lambda {
    order(Arel.sql("CASE blood_requests.urgency WHEN 'high' THEN 0 ELSE 1 END"), :tier_entered_at, :id)
  }
  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  def terminal?
    TERMINAL_STATUSES.include?(status)
  end

  def quantity_remaining
    quantity_requested - quantity_reserved - quantity_issued
  end

  def allocation_status
    return status if terminal?
    return "fulfilled" if quantity_issued >= quantity_requested

    if status == "cancellation_requested"
      return "cancellation_requested" if quantity_reserved.positive?

      return quantity_issued.positive? ? "closed_partially_fulfilled" : "cancelled"
    end

    return "partially_issued" if quantity_issued.positive?
    return "waiting_for_stock" if quantity_reserved.zero?
    return "reserved" if quantity_reserved == quantity_requested

    "partially_reserved"
  end

  def as_technician_json
    as_requester_json.merge(
      hospital: { id: hospital.id, name: hospital.name },
      active_reservations: reservations.active.includes(:blood_unit).map(&:as_technician_json)
    )
  end

  def as_requester_json
    {
      id: id,
      submitted_at: created_at,
      needed_by: needed_by,
      blood_group: blood_group,
      component_type: component_type,
      quantity_requested: quantity_requested,
      quantity_reserved: quantity_reserved,
      quantity_issued: quantity_issued,
      quantity_remaining: quantity_remaining,
      urgency: urgency,
      status: status,
      ward: ward,
      reference_code: reference_code,
      note: note,
      rejection_reason: rejection_reason,
      cancellation_reason: cancellation_reason,
      updated_at: updated_at,
      history: requester_history
    }
  end

  private

  def requester_history
    events = [ { status: "submitted", at: created_at } ]
    related_audits.each do |event|
      event_status = event.details["request_status"] || event.details["status"]
      next unless STATUSES.include?(event_status)

      events << { status: event_status, at: event.created_at }
    end
    events << { status: status, at: updated_at } unless events.any? { |event| event[:status] == status }
    events.uniq { |event| [ event[:status], event[:at]&.to_i ] }.sort_by { |event| event[:at] || Time.at(0) }
  end

  def related_audits
    direct = AuditEvent.where(entity_type: self.class.name, entity_id: id)
    related = AuditEvent.where("details ->> 'blood_request_id' = ?", id.to_s)
    direct.or(related).order(:created_at, :id)
  end

  def quantity_invariant
    return unless quantity_requested && quantity_reserved && quantity_issued
    return if quantity_reserved + quantity_issued <= quantity_requested

    errors.add(:base, "Reserved and issued quantities cannot exceed the requested quantity")
  end

  def reference_is_not_an_id
    reference = reference_code.to_s
    return unless reference.match?(ID_LIKE) || reference.match?(IDENTIFYING_TEXT)

    errors.add(:reference_code, "looks like a personal ID; do not enter patient identifiers")
  end

  def note_has_no_identifying_text
    return unless note.to_s.match?(IDENTIFYING_TEXT)

    errors.add(:note, "must not contain patient or personal identifiers")
  end

  def institutions_are_linked
    return if hospital_id.blank? || blood_bank_id.blank?

    linked = HospitalBankLink.active.exists?(
      hospital_id: hospital_id,
      blood_bank_id: blood_bank_id
    )
    errors.add(:blood_bank, "is not linked to this hospital") unless linked
  end

  def needed_by_is_in_future
    return if needed_by.blank? || needed_by > Time.current

    errors.add(:needed_by, "must be in the future")
  end
end
