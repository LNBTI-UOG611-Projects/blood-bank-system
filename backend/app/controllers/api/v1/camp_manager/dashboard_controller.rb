module Api
  module V1
    module CampManager
      # The Camp manager's home page in ONE request. Own blood bank only (FR-03).
      class DashboardController < ApplicationController
        before_action -> { require_role!(:camp_manager) }

        # GET /api/v1/camp_manager/dashboard
        def show
          camps = BloodCamp.for_bank(current_user.institution_id)
          upcoming = camps.published.where("starts_at > ?", Time.current)
          next_camp = upcoming.order(:starts_at, :id).first

          render json: {
            upcoming_camps: upcoming.count,
            next_camp: next_camp && { id: next_camp.id, name: next_camp.name, venue: next_camp.venue, starts_at: next_camp.starts_at },
            pending_approval: camps.where(status: "pending_approval").count,
            booked_donors: Appointment.where(camp_id: upcoming.select(:id), status: "booked").count,
            offers_waiting: CampSponsorship.where(camp_id: camps.select(:id), status: "proposed").count
          }
        end
      end
    end
  end
end
