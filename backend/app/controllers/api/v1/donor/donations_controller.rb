module Api
  module V1
    module Donor
      # Donor > My donations: the logged-in donor's own donation history (read-only).
      class DonationsController < ApplicationController
        before_action -> { require_role!(:donor) }

        DEFAULT_INTERVAL_DAYS = 120

        # GET /api/v1/donor/donations
        def index
          donor = Donors.for_user(current_user)
          return render json: { donations: [], summary: summary([]) } unless donor

          rows = Donation.where(donor_id: donor.id).includes(:blood_bank).order(collected_at: :desc, id: :desc).to_a
          render json: { donations: rows.map { |d| row(d) }, summary: summary(rows) }
        end

        private

        def row(d)
          { id: d.id, collected_at: d.collected_at, blood_bank: d.blood_bank&.name, volume_ml: d.volume_ml,
            precheck_outcome: d.precheck_outcome, status: d.status }
        end

        def summary(rows)
          done = rows.select { |d| d.status == "completed" }
          last = done.first&.collected_at&.to_date
          { total: done.size, total_volume_ml: done.sum { |d| d.volume_ml.to_i },
            last_donation: last, next_eligible: last && (last + interval_days) }
        end

        # Active rule set (FR-45) decides the gap between donations; fall back to 120 days
        def interval_days
          settings = RuleSet.find_by(status: "active")&.settings || {}
          (settings["donation_interval_days"] || DEFAULT_INTERVAL_DAYS).to_i
        end
      end
    end
  end
end