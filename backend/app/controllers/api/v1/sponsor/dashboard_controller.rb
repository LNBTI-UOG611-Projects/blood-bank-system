module Api
  module V1
    module Sponsor
      class DashboardController < BaseController
        def show
          offers = current_sponsor.camp_sponsorships
          upcoming = offers.joins(:camp)
                           .where(status: %w[proposed accepted])
                           .where("blood_camps.ends_at >= ?", Time.current)
                           .includes(camp: :blood_bank)
                           .order("blood_camps.starts_at ASC")
                           .limit(5)

          render json: {
            summary: {
              supported_camps: offers.where(status: %w[accepted fulfilled]).distinct.count(:camp_id),
              proposed_offers: offers.where(status: "proposed").count,
              fulfilled_offers: offers.where(status: "fulfilled").count,
              published_camps: BloodCamp.published.where("ends_at >= ?", Time.current).count
            },
            upcoming_offers: upcoming.map(&:as_sponsor_json),
            last_updated_at: Time.current
          }
        end
      end
    end
  end
end
