module Api
  module V1
    module BankManager
      # Every Blood Bank Manager endpoint: role check + the manager's OWN blood bank only (FR-03).
      class BaseController < ApplicationController
        include BankScoped

        before_action -> { require_role!(:bank_manager) }
        before_action :require_active_bank!

        private

        # Demo rows (rails demo:seed) start with DEMO- so the screen can say so honestly
        def demo_data?
          BloodUnit.for_bank(bank.id).where("unit_code LIKE 'DEMO-%'").exists?
        end
      end
    end
  end
end
