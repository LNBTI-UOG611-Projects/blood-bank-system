# FR-02: Admin provisions/disables staff accounts and assigns role + institution.
# Role changes are audited and cannot be self-approved (PRD §7.1).
module Api
  module V1
    module Admin
      class UsersController < BaseController
        def index
          users = User.includes(:institution).order(:role, :full_name)
          users = users.where(role: params[:role]) if params[:role].present?
          render json: users.map { |u| View.user(u) }
        end

        def create
          p = params.require(:user).permit(:email, :full_name, :role, :institution_id, :password)
          unless Bbms::Vocabulary::STAFF_ROLES.include?(p[:role])
            raise Bbms::Error.new("Donor and sponsor accounts self-register.")
          end
          user = ApplicationRecord.transaction do
            u = User.create!(p)
            Audit.record!(action: "user.provisioned", record: u, changes: { role: u.role, institution_id: u.institution_id })
            u
          end
          render json: View.user(user), status: :created
        end

        def update
          user = User.find(params[:id])
          raise Bbms::Forbidden.new("You cannot change your own role or scope.") if user == current_user

          p = params.require(:user).permit(:full_name, :role, :institution_id)
          ApplicationRecord.transaction do
            user.assign_attributes(p)
            scope_changed = user.role_changed? || user.institution_id_changed?
            user.session_version += 1 if scope_changed
            user.save!
            Audit.record!(action: "user.updated", record: user, changes: user.saved_changes.slice("role", "institution_id", "full_name"))
          end
          render json: View.user(user)
        end

        def disable
          user = User.find(params[:id])
          raise Bbms::Forbidden.new("You cannot disable your own account.") if user == current_user

          ApplicationRecord.transaction do
            user.disable!(actor: current_user)
            Audit.record!(action: "user.disabled", record: user, reason: params[:reason])
          end
          render json: View.user(user)
        end

        def enable
          user = User.find(params[:id])
          ApplicationRecord.transaction do
            user.update!(active: true, disabled_at: nil)
            Audit.record!(action: "user.enabled", record: user)
          end
          render json: View.user(user)
        end

        # Sets a temporary password; never reveals the existing one (AC-01).
        def reset_password
          user = User.find(params[:id])
          temp = SecureRandom.alphanumeric(12)
          ApplicationRecord.transaction do
            user.update!(password: temp, session_version: user.session_version + 1)
            Audit.record!(action: "user.password_reset_by_admin", record: user)
          end
          render json: { temporary_password: temp, note: "Share through a separate channel. Shown once." }
        end
      end
    end
  end
end
