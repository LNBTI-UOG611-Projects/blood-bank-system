module Api
  module V1
    module Admin
      # FR-02: the Admin manages every account. Each change goes through Accounts (audited).
      class UsersController < ApplicationController
        PER_PAGE = 20

        before_action -> { require_role!(:admin) }
        before_action :set_user, only: %i[show update disable enable reset_password]

        # GET /api/v1/admin/users?q=kasuni&role=technician&institution_id=1&status=active&page=1
        def index
          users = User.includes(:institution).order(:role, :email)
          users = users.where("users.email ILIKE :q OR users.full_name ILIKE :q", q: "%#{User.sanitize_sql_like(params[:q])}%") if params[:q].present?
          users = users.where(role: params[:role]) if params[:role].present?
          users = users.where(institution_id: params[:institution_id]) if params[:institution_id].present?
          users = users.where(active: params[:status] == "active") if %w[active disabled].include?(params[:status])

          page  = [params[:page].to_i, 1].max
          size  = per_page(PER_PAGE)
          total = users.count

          render json: {
            users: users.offset((page - 1) * size).limit(size).map(&:as_admin_json),
            meta: { page: page, per_page: size, total: total, pages: (total / size.to_f).ceil }
          }
        end

        # GET /api/v1/admin/users/:id
        def show
          render json: { user: @user.as_admin_json }
        end

        # POST /api/v1/admin/users — returns the temporary password ONCE
        def create
          user, password = Accounts.create!(actor: current_user, attrs: create_params, ip: request.remote_ip)
          render json: { user: user.as_admin_json, temporary_password: password }, status: :created
        end

        # PATCH /api/v1/admin/users/:id
        def update
          user = Accounts.update!(actor: current_user, user: @user, attrs: update_params, ip: request.remote_ip)
          render json: { user: user.as_admin_json }
        end

        # POST /api/v1/admin/users/:id/disable  { "reason": "..." }
        def disable
          user = Accounts.disable!(actor: current_user, user: @user, reason: params[:reason].to_s.strip, ip: request.remote_ip)
          render json: { user: user.as_admin_json }
        end

        # POST /api/v1/admin/users/:id/enable
        def enable
          user = Accounts.enable!(actor: current_user, user: @user, ip: request.remote_ip)
          render json: { user: user.as_admin_json }
        end

        # POST /api/v1/admin/users/:id/reset_password — returns a NEW temporary password ONCE
        def reset_password
          password = Accounts.reset_password!(actor: current_user, user: @user, ip: request.remote_ip)
          render json: { user: @user.as_admin_json, temporary_password: password }
        end

        private

        def set_user
          @user = User.includes(:institution).find(params[:id]) # unknown id → 404
        end

        # Strong parameters: the Admin never sends a password, active flag or session_version
        def create_params
          params.expect(user: [:email, :full_name, :role, :institution_id])
        end

        def update_params
          params.expect(user: [:full_name, :role, :institution_id])
        end
      end
    end
  end
end
