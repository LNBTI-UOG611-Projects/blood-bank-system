# FR-32: two-technician prototype issue.
module Api
  module V1
    class IssuesController < ApplicationController
      before_action -> { allow!(:technician, :bank_manager) }

      def index
        issues = Issue.joins(:blood_unit).where(blood_units: { blood_bank_id: current_user.blood_bank_id })
                      .includes(:initiated_by, :confirmed_by, :blood_unit)
        issues = params[:state].present? ? issues.where(state: params[:state]) : issues.pending
        render json: issues.order(created_at: :desc).limit(100).map { |i| View.issue(i) }
      end

      def create
        allow!(:technician)
        res = Reservation.find(params.require(:reservation_id))
        scoped!(res, res.blood_unit.blood_bank_id)
        render json: View.issue(Issues::Initiate.call(reservation: res, actor: current_user)), status: :created
      end

      def confirm
        allow!(:technician)
        issue = Issue.find(params[:id])
        scoped!(issue, issue.blood_unit.blood_bank_id)
        render json: View.issue(Issues::Confirm.call(issue: issue, actor: current_user))
      end
    end
  end
end
