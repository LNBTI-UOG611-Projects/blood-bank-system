module Api
  module V1
    module Sponsor
      class CampsController < BaseController
        def index
          camps = published_camps
          camps = camps.where("ends_at >= ?", Time.current) unless params[:include_past] == "true"
          camps = camps.where(district: params[:district]) if params[:district].present?

          render json: { camps: camps.order(:starts_at, :id).map(&:as_sponsor_json) }
        end

        def show
          render json: { camp: published_camps.find(params[:id]).as_sponsor_json }
        end

        private

        def published_camps
          BloodCamp.published.includes(:blood_bank)
        end
      end
    end
  end
end
