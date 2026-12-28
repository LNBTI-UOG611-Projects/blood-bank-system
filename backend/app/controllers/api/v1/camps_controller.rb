module Api
  module V1
    # Public list of published camps for the landing page. No login, NO personal data.
    class CampsController < ApplicationController
      skip_before_action :authenticate_user!

      # GET /api/v1/camps/published
      def published
        camps = BloodCamp.published.where("ends_at >= ?", Time.current).includes(:blood_bank).order(:starts_at)
        render json: {
          camps: camps.map do |c|
            { id: c.id, name: c.name, venue: c.venue, district: c.district, starts_at: c.starts_at,
              ends_at: c.ends_at, capacity: c.capacity, blood_bank_name: c.blood_bank&.name }
          end
        }
      end
    end
  end
end