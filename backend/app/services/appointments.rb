# FR-10: what a Donor and a Camp manager can do with camp registrations.
# Same pattern as Camps and Donors: change + audit row in ONE transaction (AD-7, AC-20).
module Appointments
  # Donor: pre-register for a published camp.
  def self.register!(actor:, camp_id:, ip: nil)
    donor = Donors.for_user(actor)
    raise ServiceError.new("Complete your donor profile first") unless donor

    camp = BloodCamp.published.find(camp_id)
    appointment = Appointment.new(donor_id: donor.id, camp_id: camp.id, scheduled_at: camp.starts_at, status: "booked")

    Appointment.transaction do
      appointment.save!
      Audit.record!(actor: actor, action: "appointment.registered", entity: appointment, ip: ip,
                    details: { camp_id: camp.id })
    end

    appointment
  end

  # Donor: cancel their own booking (only a booked one).
  def self.cancel!(actor:, appointment_id:, ip: nil)
    donor = Donors.for_user(actor)
    raise ServiceError.new("Complete your donor profile first") unless donor

    appointment = Appointment.where(donor_id: donor.id).find(appointment_id)
    raise ServiceError.new("Only a booked registration can be cancelled") unless appointment.booked?

    Appointment.transaction do
      appointment.update!(status: "cancelled")
      Audit.record!(actor: actor, action: "appointment.cancelled", entity: appointment, ip: ip,
                    details: { camp_id: appointment.camp_id })
    end

    appointment
  end

  # Donor: my active registrations.
  def self.for_donor(actor)
    donor = Donors.for_user(actor)
    return Appointment.none unless donor

    Appointment.where(donor_id: donor.id).newest_first
  end

  # Camp manager: registrations of ONE camp of their own blood bank (another bank's camp = 404).
  def self.for_camp_manager(actor:, camp_id:)
    camp = BloodCamp.for_bank(actor.institution_id).find(camp_id)
    [camp, Appointment.where(camp_id: camp.id).includes(:donor).order(:scheduled_at, :id)]
  end
end