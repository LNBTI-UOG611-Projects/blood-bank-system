# FR-41: role-specific, institution-scoped operational summary.
module Api
  module V1
    class DashboardController < ApplicationController
      def show
        render json: send("for_#{current_user.role}").merge(generated_at: Time.current, synthetic: true)
      end

      private

      def bank_id = current_user.blood_bank_id

      def stock_block
        s = Inventory::Stock.new(blood_bank_id: bank_id)
        summary = s.summary
        { total_available: summary[:rows].sum { |r| r[:available] },
          low_stock: summary[:rows].select { |r| r[:low_stock] && r[:component] == "RedCells" },
          near_expiry_count: s.near_expiry.count, rule_set: summary[:rule_set] }
      end

      def queue_block
        open = HospitalRequest.where(blood_bank_id: bank_id).open
        oldest = open.minimum(:tier_entered_at)
        { open_high: open.where(urgency: "High").count, open_standard: open.where(urgency: "Standard").count,
          oldest_waiting_minutes: oldest ? ((Time.current - oldest) / 60).round : nil }
      end

      def for_technician
        { stock: stock_block, queue: queue_block,
          pending_issues: Issue.pending.joins(:blood_unit).where(blood_units: { blood_bank_id: bank_id }).count,
          pending_screening: BloodUnit.where(blood_bank_id: bank_id, state: "PendingScreening").count,
          donations_today: Donation.where(blood_bank_id: bank_id).where("collected_at >= ?", Time.current.beginning_of_day).count }
      end

      def for_bank_manager
        for_technician.merge(
          quarantined: BloodUnit.where(blood_bank_id: bank_id, state: "Quarantined").count,
          discarded_30d: BloodUnit.where(blood_bank_id: bank_id, state: "Discarded").where("updated_at >= ?", 30.days.ago).count,
          camps_upcoming: Camp.where(blood_bank_id: bank_id, status: "Published").where("starts_at >= ?", Time.current).count
        )
      end

      def for_medical_officer
        { stock: stock_block,
          camps_pending_approval: Camp.where(blood_bank_id: bank_id, status: "PendingApproval").count,
          donors: Donor.where(home_bank_id: bank_id).count,
          campaigns_open: Campaign.where(blood_bank_id: bank_id, kind: "callup").where.not(status: "Sent").count }
      end

      def for_camp_manager
        camps = Camp.where(blood_bank_id: bank_id)
        { camps_by_status: camps.group(:status).count,
          offers_proposed: SponsorshipOffer.where(camp: camps, status: "Proposed").count,
          next_camp: camps.published.where("starts_at >= ?", Time.current).order(:starts_at).first&.then { |c| View.public_camp(c) } }
      end

      def for_hospital_requester
        reqs = HospitalRequest.where(hospital_id: current_user.hospital_id)
        { open_requests: reqs.open.count, by_state: reqs.group(:state).count,
          fulfilled_30d: reqs.where(state: "Fulfilled").where("updated_at >= ?", 30.days.ago).count }
      end

      def for_donor
        donor = current_user.donor
        { last_donation_at: donor&.last_donation_at, donations: donor&.donations&.count.to_i,
          upcoming_camps: Camp.published.where("starts_at >= ?", Time.current).count,
          unread_callups: donor ? donor.campaign_messages.where(state: "SimulatedDelivered").count : 0 }
      end

      def for_sponsor
        offers = current_user.sponsor&.sponsorship_offers || SponsorshipOffer.none
        { offers_by_status: offers.group(:status).count, upcoming_camps: Camp.published.where("starts_at >= ?", Time.current).count }
      end

      def for_admin
        { users_by_role: User.group(:role).count, disabled_users: User.where(active: false).count,
          institutions: Institution.group(:kind).count, active_rule_set: RuleSet.active&.version,
          audit_events_24h: AuditEvent.where("created_at >= ?", 24.hours.ago).count }
      end
    end
  end
end
