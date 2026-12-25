module Api
  module V1
    class HealthController < ApplicationController
        skip_before_action :authenticate_user!

      # GET /api/v1/health — proves Rails is running and can reach Supabase
      def show
        ActiveRecord::Base.connection.execute("SELECT 1")

        render json: {
          status: "ok",
          database: "connected",
          rails: Rails.version,
          ruby: RUBY_VERSION,
          time: Time.current
        }
      rescue ActiveRecord::ActiveRecordError
        render json: { status: "error", database: "unreachable" }, status: :service_unavailable
      end
    end
  end
end
