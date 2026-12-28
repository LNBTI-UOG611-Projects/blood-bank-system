module Api
  module V1
    module Donor
      # FR-10: the donor pre-registers for a published camp and cancels their own booking.
      class AppointmentsController < ApplicationController
        before_action -> { require_role!(:donor) }

        # GET /api/v1/donor/appointments
        def index
          render json: { appointments: Appointments.for_donor(current_user).map(&:as_api_json) }
        end

        # POST /api/v1/donor/appointments  { "camp_id": 1 }
        def create
          appointment = Appointments.register!(actor: current_user, camp_id: params[:camp_id], ip: request.remote_ip)
          render json: { appointment: appointment.as_api_json }, status: :created
        end

        # POST /api/v1/donor/appointments/:id/cancel
        def cancel
          appointment = Appointments.cancel!(actor: current_user, appointment_id: params[:id], ip: request.remote_ip)
          render json: { appointment: appointment.as_api_json }
        end
      end
    end
  end
end