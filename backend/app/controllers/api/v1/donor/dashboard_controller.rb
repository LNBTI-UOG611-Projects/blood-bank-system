module Api
  module V1
    module Donor
      # Donor home numbers in ONE request (the donor's own data only).
      class DashboardController < ApplicationController
        before_action -> { require_role!(:donor) }

        DEFAULT_INTERVAL_DAYS = 120

        # GET /api/v1/donor/dashboard  ({ "profile_completed": false } until the profile exists)
        def show
          donor = Donors.for_user(current_user)
          return render json: { profile_completed: false } unless donor

          done = Donation.where(donor_id: donor.id, status: "completed").order(collected_at: :desc)
          last = done.first&.collected_at&.to_date
          booking = Appointment.where(donor_id: donor.id, status: "booked").where("scheduled_at > ?", Time.current)
                               .includes(:camp).order(:scheduled_at).first

          render json: {
            profile_completed: true,
            blood_group: donor.blood_group,
            total_donations: done.count,
            last_donation: last,
            next_eligible: last && (last + interval_days),
            next_camp: booking && { name: booking.camp&.name, starts_at: booking.scheduled_at }
          }
        end

        private

        def interval_days
          settings = RuleSet.find_by(status: "active")&.settings || {}
          (settings["donation_interval_days"] || DEFAULT_INTERVAL_DAYS).to_i
        end
      end
    end
  end
end