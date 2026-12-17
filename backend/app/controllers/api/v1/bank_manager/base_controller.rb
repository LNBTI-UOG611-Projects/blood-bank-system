module Api
  module V1
    module BankManager
      # Every Blood Bank Manager endpoint: role check + the manager's OWN blood bank only (FR-03).
      # The bank always comes from the logged-in account, never from the URL or the form.
      class BaseController < ApplicationController
        PER_PAGE = 50

        before_action -> { require_role!(:bank_manager) }
        before_action :require_active_bank!

        private

        def bank
          @bank ||= current_user.institution
        end

        def require_active_bank!
          return if performed? # require_role! already answered 403
          return if bank&.blood_bank? && bank.active?

          render json: { error: "Your blood bank is switched off. Ask the Admin." }, status: :forbidden
        end

        def page
          [params[:page].to_i, 1].max
        end

        def paged(scope)
          total = scope.count
          [scope.offset((page - 1) * PER_PAGE).limit(PER_PAGE), { page: page, per_page: PER_PAGE, total: total, pages: (total / PER_PAGE.to_f).ceil }]
        end

        # Demo rows (rails demo:seed) start with DEMO- so the screen can say so honestly
        def demo_data?
          BloodUnit.for_bank(bank.id).where("unit_code LIKE 'DEMO-%'").exists?
        end
      end
    end
  end
end
