# FR-14: record a supplied synthetic screening status for a donation and apply it
# to every linked unit. The system records; it never interprets results.
module Inventory
  class RecordScreening
    def self.call(...) = new(...).call

    def initialize(donation:, actor:, status:, scenario_reference:, correction_reason: nil)
      @donation = donation
      @actor = actor
      @status = status
      @scenario_reference = scenario_reference
      @correction_reason = correction_reason
    end

    def call
      ApplicationRecord.transaction do
        previous = @donation.latest_screening
        if previous && previous.status != "Pending" && @correction_reason.blank?
          raise Bbms::Error.new("A reason is required to correct a recorded screening status.")
        end

        event = @donation.screening_events.create!(
          status: @status, scenario_reference: @scenario_reference,
          correction_reason: @correction_reason, recorded_by: @actor, recorded_at: Time.current
        )
        Audit.record!(action: "screening.recorded", record: event, actor: @actor, reason: @correction_reason,
                      changes: { from: previous&.status, to: @status, donation_id: @donation.id })

        @donation.blood_units.lock.each do |unit|
          unit.update!(screening_event: event)
          ApplyScreening.call(unit: unit, actor: @actor)
        end
        event
      end
    end
  end
end
