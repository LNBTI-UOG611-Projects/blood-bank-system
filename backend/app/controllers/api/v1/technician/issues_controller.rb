module Api
  module V1
    module Technician
      class IssuesController < BaseController
        def index
          Reservations::Expire.call!(bank_id: bank.id, actor: current_user)
          issues = BloodIssue.joins(:blood_unit).where(blood_units: { blood_bank_id: bank.id })
                             .includes(:initiator, :confirmer, :blood_unit).order(created_at: :desc)
          render json: { blood_issues: issues.limit(100).map(&:as_technician_json) }
        end

        def create
          issues = Issues::Initiate.call!(
            actor: current_user,
            reservation_ids: params[:reservation_ids],
            ip: request.remote_ip
          )
          render json: { blood_issues: issues.map(&:as_technician_json) }, status: :created
        end

        def confirm
          issue = BloodIssue.joins(:blood_unit).where(blood_units: { blood_bank_id: bank.id }).find(params[:id])
          confirmed = Issues::Confirm.call!(actor: current_user, issue: issue, ip: request.remote_ip)
          render json: { blood_issue: confirmed.as_technician_json }
        end
      end
    end
  end
end
