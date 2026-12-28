module Api
  module V1
    module CampManager
      # FR-10: the Camp manager sees who pre-registered for a camp of their own blood bank.
      class RegistrationsController < ApplicationController
        before_action -> { require_role!(:camp_manager) }

        # GET /api/v1/camp_manager/registrations?camp_id=1
        def index
          camp, appointments = Appointments.for_camp_manager(actor: current_user, camp_id: params[:camp_id])
          render json: {
            camp: { id: camp.id, name: camp.name, capacity: camp.capacity },
            registrations: appointments.map { |a| row(a) }
          }
        end

        private

        # Privacy: the phone number is masked (077 ••• 4567)
        def row(appointment)
          donor = appointment.donor
          digits = donor.phone.to_s
          masked = digits.length > 6 ? "#{digits[0, 3]} ••• #{digits[-4, 4]}" : "•••"
          { id: appointment.id, scheduled_at: appointment.scheduled_at, status: appointment.status,
            donor_name: donor.full_name, blood_group: donor.blood_group, phone: masked }
        end
      end
    end
  end
end