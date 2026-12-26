module Api
  module V1
    module Technician
      class DonorsController < BaseController
        def index
          donors = ::Donor.where(status: "active").includes(:donor_deferrals).order(:full_name)
          if params[:query].present?
            query = "%#{ActiveRecord::Base.sanitize_sql_like(params[:query].to_s.strip)}%"
            donors = donors.where("full_name ILIKE ? OR CAST(id AS TEXT) ILIKE ?", query, query)
          end
          render json: { donors: donors.limit(50).map(&:as_technician_json) }
        end
      end
    end
  end
end
