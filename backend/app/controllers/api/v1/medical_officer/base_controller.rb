module Api
  module V1
    module MedicalOfficer
      # Every Medical Officer In-Charge endpoint: role check + the officer's OWN blood bank only.
      # The officer approves camps, manages donor records and call-ups, but never registers,
      # screens or issues units (PRD §3, least privilege).
      class BaseController < ApplicationController
        include BankScoped

        before_action -> { require_role!(:medical_officer) }
        before_action :require_active_bank!

        private

        def camp_json(camp)
          camp.as_api_json.merge(
            manager_name: camp.manager&.full_name,
            approved_by_name: camp.approver&.full_name,
            approved_at: camp.approved_at,
            updated_at: camp.updated_at
          )
        end
      end
    end
  end
end
