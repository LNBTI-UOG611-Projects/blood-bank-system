module Api
  module V1
    module CampManager
      # Camp manager home numbers in ONE request (own blood bank only, FR-03).
      class DashboardController < ApplicationController
        before_action -> { require_role!(:camp_manager) }

        # GET /api/v1/camp_manager/dashboard
        def show
          camps = BloodCamp.for_bank(current_user.institution_id)
          upcoming = camps.where(status: "published").where("starts_at > ?", Time.current)
          registered = Appointment.where(camp_id: upcoming.select(:id), status: "booked").count
          next_camp = upcoming.order(:starts_at, :id).first

          render json: {
            upcoming: upcoming.count,
            pending_approval: camps.where(status: "pending_approval").count,
            drafts: camps.where(status: "draft").count,
            completed: camps.where(status: "completed").count,
            registered_donors: registered,
            next_camp: next_camp && { id: next_camp.id, name: next_camp.name, starts_at: next_camp.starts_at }
          }
        end
      end
    end
  end
end