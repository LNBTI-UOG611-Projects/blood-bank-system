module Api
  module V1
    module Admin
      # FR-02: the Admin manages blood banks and hospitals (master data).
      class InstitutionsController < ApplicationController
        before_action -> { require_role!(:admin) }
        before_action :set_institution, only: %i[show update deactivate activate]

        # GET /api/v1/admin/institutions?kind=blood_bank&status=active&q=colombo
        # Small list, so no paging. Each row has its active staff count.
        def index
          institutions = Institution.order(:kind, :name)
          institutions = institutions.where(kind: params[:kind]) if Institution::KINDS.include?(params[:kind])
          institutions = institutions.where(active: params[:status] == "active") if %w[active inactive].include?(params[:status])
          if params[:q].present?
            q = "%#{Institution.sanitize_sql_like(params[:q])}%"
            institutions = institutions.where("name ILIKE :q OR district ILIKE :q", q: q)
          end

          staff = User.where(active: true, institution_id: institutions.select(:id)).group(:institution_id).count
          render json: { institutions: institutions.map { |i| i.as_api_json.merge(active_staff: staff[i.id] || 0) } }
        end

        # GET /api/v1/admin/institutions/:id — with its links and staff count
        def show
          linked = @institution.hospital? ? @institution.linked_blood_banks : @institution.linked_hospitals
          render json: {
            institution: @institution.as_api_json.merge(
              active_staff: @institution.users.where(active: true).count,
              linked: linked.order(:name).map { |i| { id: i.id, name: i.name, kind: i.kind } }
            )
          }
        end

        # POST /api/v1/admin/institutions
        def create
          institution = Institutions.create!(actor: current_user, attrs: create_params, ip: request.remote_ip)
          render json: { institution: institution.as_api_json }, status: :created
        end

        # PATCH /api/v1/admin/institutions/:id — kind cannot be changed
        def update
          institution = Institutions.update!(actor: current_user, institution: @institution, attrs: update_params, ip: request.remote_ip)
          render json: { institution: institution.as_api_json }
        end

        # POST /api/v1/admin/institutions/:id/deactivate  { "reason": "..." }
        def deactivate
          institution = Institutions.deactivate!(actor: current_user, institution: @institution,
                                                 reason: params[:reason].to_s.strip, ip: request.remote_ip)
          render json: { institution: institution.as_api_json }
        end

        # POST /api/v1/admin/institutions/:id/activate
        def activate
          institution = Institutions.activate!(actor: current_user, institution: @institution, ip: request.remote_ip)
          render json: { institution: institution.as_api_json }
        end

        private

        def set_institution
          @institution = Institution.find(params[:id])
        end

        def create_params
          params.expect(institution: [:name, :kind, :district, :phone, :bank_type])
        end

        def update_params
          params.expect(institution: [:name, :district, :phone, :bank_type])
        end
      end
    end
  end
end
