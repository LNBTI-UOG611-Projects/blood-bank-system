module Api
  module V1
    module Technician
      class DashboardController < BaseController
        def show
          Reservations::Expire.call!(bank_id: bank.id, actor: current_user)
          units = scoped_units
          render json: {
            blood_bank: bank.as_api_json,
            counts: {
              available: units.available.count,
              pending_screening: units.where(status: "pending_screening").count,
              expiring_in_7_days: units.available.where("expires_at <= ?", 7.days.from_now).count,
              active_requests: scoped_requests.in_queue.count,
              awaiting_issue_confirmation: BloodIssue.joins(:blood_unit).where(blood_units: { blood_bank_id: bank.id }, status: "initiated").count
            },
            request_queue: scoped_requests.in_queue.queue_order.limit(5).map(&:as_technician_json),
            pending_issues: BloodIssue.joins(:blood_unit).where(blood_units: { blood_bank_id: bank.id }, status: "initiated").includes(:initiator, :blood_unit).limit(5).map(&:as_technician_json)
          }
        end
      end
    end
  end
end
