module Api
  module V1
    module Donor
      # FR-13: the donor sees their own donations (never another donor's), newest first.
      class DonationsController < ApplicationController
        before_action -> { require_role!(:donor) }

        # GET /api/v1/donor/donations
        def index
          donor = Donors.for_user(current_user)
          donations = donor ? Donation.where(donor_id: donor.id).includes(:blood_bank, :camp).order(collected_at: :desc, id: :desc).to_a : []

          render json: { donations: donations.map { |d| row(d) }, summary: summary(donations) }
        end

        private

        def row(donation)
          { id: donation.id, collected_at: donation.collected_at, place: donation.camp&.name || donation.blood_bank.name,
            volume_ml: donation.volume_ml, precheck_outcome: donation.precheck_outcome, status: donation.status }
        end

        # next_eligible_on uses the interval of the active rule set (a synthetic rule, not medical advice)
        def summary(donations)
          completed = donations.select { |d| d.status == "completed" }
          last = completed.first&.collected_at&.to_date
          interval = RuleSet.active_set&.donation_interval_days
          { total: completed.size, total_volume_ml: completed.sum { |d| d.volume_ml.to_i },
            last_donation_on: last, next_eligible_on: last && interval && last + interval }
        end
      end
    end
  end
end
