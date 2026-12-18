module Api
  module V1
    module BankManager
      # FR-18 / FR-41: everything on the manager's home page in ONE request (own bank only).
      class DashboardController < BaseController
        # GET /api/v1/bank_manager/dashboard
        def show
          rules  = RuleSet.active_set
          counts = Inventory::Stock.counts(bank.id)
          expiring = Inventory::Stock.expiring(bank.id, rules)
          queue = BloodRequest.for_bank(bank.id).in_queue
          oldest = queue.minimum(:tier_entered_at)
          active_res = Reservation.active.joins(:blood_unit).where(blood_units: { blood_bank_id: bank.id })

          render json: {
            bank: { id: bank.id, name: bank.name },
            generated_at: Time.current, # FR-41: show when the numbers were taken
            demo_data: demo_data?,
            rule_set: rules && { id: rules.id, version: rules.version, label: rules.label },
            stock: {
              blood_groups: BloodTypes::GROUPS, components: BloodTypes::COMPONENTS,
              counts: counts, by_group: Inventory::Stock.totals_by_group(counts),
              total_available: counts.values.sum { |c| c.values.sum }
            },
            units_by_status: BloodUnit.for_bank(bank.id).group(:status).count,
            warnings: {
              low_stock: Inventory::Stock.low_stock(bank.id, rules, counts), # nil = no active rule set
              expiry_warning_days: rules&.expiry_warning_days,
              expiring_count: expiring.count,
              expiring_units: expiring.limit(5).map { |u| unit_summary(u) }
            },
            requests: {
              in_queue: queue.count,
              high: queue.where(urgency: "high").count,
              standard: queue.where(urgency: "standard").count,
              cancellation_requested: BloodRequest.for_bank(bank.id).where(status: "cancellation_requested").count,
              oldest_waiting_minutes: oldest && ((Time.current - oldest) / 60).floor
            },
            reservations: {
              active: active_res.count,
              ending_within_10_minutes: active_res.where(reservations: { expires_at: ..10.minutes.from_now }).count
            },
            donations_last_7_days: donations_by_day
          }
        end

        private

        def unit_summary(unit)
          unit.slice(:id, :unit_code, :blood_group, :component_type, :expires_at)
        end

        # One entry per day (Asia/Colombo dates), zeros included
        def donations_by_day
          zone = ActiveSupport::TimeZone["Asia/Colombo"]
          start = zone.today - 6
          times = Donation.for_bank(bank.id).where(collected_at: zone.local(start.year, start.month, start.day)..).pluck(:collected_at)
          per_day = times.map { |t| t.in_time_zone(zone).to_date }.tally
          (start..zone.today).map { |d| { date: d.iso8601, count: per_day[d] || 0 } }
        end
      end
    end
  end
end
