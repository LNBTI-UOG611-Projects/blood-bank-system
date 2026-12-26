module Api
  module V1
    module Admin
      # Admin dashboard home: every number in ONE small request (counts only, no personal data).
      class StatsController < ApplicationController
        before_action -> { require_role!(:admin) }

        # GET /api/v1/admin/stats
        def show
          render json: {
            users: {
              total: User.count,
              active: User.where(active: true).count,
              disabled: User.where(active: false).count,
              by_role: User.where(active: true).group(:role).count
            },
            institutions: {
              blood_banks: Institution.active.blood_banks.count,
              hospitals: Institution.active.hospitals.count,
              inactive: Institution.where(active: false).count,
              links: HospitalBankLink.active.count
            },
            audit: {
              today: AuditEvent.where(created_at: Time.current.beginning_of_day..).count,
              denied_last_7_days: AuditEvent.where(outcome: "denied", created_at: 7.days.ago..).count
            }
          }
        end
      end
    end
  end
end
