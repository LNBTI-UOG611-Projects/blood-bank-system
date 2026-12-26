module Api
  module V1
    module MedicalOfficer
      # The Medical Officer's home page in ONE request: camps to approve, contactable donors and
      # low stock (the reason for a call-up). Campaign numbers are added with the call-up feature.
      class DashboardController < BaseController
        # GET /api/v1/medical_officer/dashboard
        def show
          rules = RuleSet.active_set
          camps = BloodCamp.for_bank(bank.id)
          upcoming = camps.where(status: "published").where("starts_at > ?", Time.current)
          pending = camps.where(status: "pending_approval").includes(:manager).order(:starts_at, :id)
          contactable = contactable_donors

          render json: {
            bank: { id: bank.id, name: bank.name },
            generated_at: Time.current,
            demo_data: camps.where("name LIKE 'Demo camp%'").exists?,
            rule_set: rules && { id: rules.id, version: rules.version, donation_interval_days: rules.donation_interval_days },
            camps: {
              pending: pending.count,
              upcoming_published: upcoming.count,
              returned: camps.where(status: "draft").where.not(rejection_reason: nil).count,
              next_pending: pending.limit(5).map { |c| camp_summary(c) },
              next_published: upcoming.includes(:manager).order(:starts_at, :id).limit(3).map { |c| camp_summary(c) }
            },
            donors: {
              active: ::Donor.where(status: "active").count,
              contactable: contactable.count,
              contactable_by_group: BloodTypes::GROUPS.index_with { |g| 0 }.merge(contactable.group(:blood_group).count.slice(*BloodTypes::GROUPS))
            },
            # nil = no active rule set (fail closed). Worst first: the smallest share of its alert level.
            low_stock: Inventory::Stock.low_stock(bank.id, rules)&.sort_by { |w| [w[:available].fdiv([w[:threshold], 1].max), w[:blood_group]] },
            callups_this_month: callups_this_month
          }
        end

        private

        # Who may receive an SMS at all (FR-37): active, consented, not opted out, not suppressed.
        # This is NOT eligibility to donate — the officer still reviews every candidate.
        def contactable_donors
          ::Donor.where(status: "active", sms_consent: true, do_not_contact: false, callup_suppressed: false)
        end

        # Call-up campaigns of this bank started this month (Sri Lanka time), and how many donors replied.
        def callups_this_month
          campaigns = SmsCampaign.call_ups.for_bank(bank.id).where.not(status: "cancelled")
                                 .where(created_at: Time.current.all_month)
          { campaigns: campaigns.count, replied: SmsLog.where(sms_campaign: campaigns).where.not(response: nil).count }
        end

        def camp_summary(camp)
          camp.slice(:id, :name, :venue, :district, :starts_at, :ends_at, :expected_donors, :status)
              .merge(manager_name: camp.manager&.full_name)
        end
      end
    end
  end
end
