module Api
  module V1
    module Admin
      # FR-02 / FR-25: the Admin decides which blood banks each hospital may request from.
      class HospitalBankLinksController < ApplicationController
        before_action -> { require_role!(:admin) }

        # GET /api/v1/admin/hospital_bank_links?hospital_id=3&blood_bank_id=1&status=active
        def index
          links = HospitalBankLink.includes(:hospital, :blood_bank).order(:hospital_id, :blood_bank_id)
          links = links.where(hospital_id: params[:hospital_id]) if params[:hospital_id].present?
          links = links.where(blood_bank_id: params[:blood_bank_id]) if params[:blood_bank_id].present?
          links = links.where(active: params[:status] == "active") if %w[active inactive].include?(params[:status])

          render json: { links: links.map(&:as_api_json) }
        end

        # POST /api/v1/admin/hospital_bank_links  { "hospital_id": 3, "blood_bank_id": 1 }
        def create
          link = Institutions.link!(actor: current_user, hospital_id: params[:hospital_id],
                                    blood_bank_id: params[:blood_bank_id], ip: request.remote_ip)
          render json: { link: link.as_api_json }, status: :created
        end

        # POST /api/v1/admin/hospital_bank_links/:id/deactivate  { "reason": "..." }
        def deactivate
          link = Institutions.unlink!(actor: current_user, link: HospitalBankLink.find(params[:id]),
                                      reason: params[:reason].to_s.strip, ip: request.remote_ip)
          render json: { link: link.as_api_json }
        end
      end
    end
  end
end
