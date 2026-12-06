# FR-36/FR-37: non-clinical candidate filter for human review. This is NOT an
# eligibility decision. Without an active named rule set, nothing is produced.
module Campaigns
  class Candidates
    def self.call(blood_bank_id:, blood_group: nil, rule_set: RuleSet.active, at: Time.current)
      raise Bbms::NoActiveRuleSet unless rule_set&.donation_interval_days

      cutoff = at - rule_set.donation_interval_days.days
      last_donation = Donation.select("donor_id, MAX(collected_at) AS last_at").group(:donor_id)

      scope = Donor.where(home_bank_id: blood_bank_id)
      scope = scope.where(blood_group: blood_group) if blood_group.present?
      scope = scope.joins("LEFT JOIN (#{last_donation.to_sql}) ld ON ld.donor_id = donors.id")
                   .select("donors.*, ld.last_at AS last_donation_at")
                   .where("ld.last_at IS NULL OR ld.last_at <= ?", cutoff)
                   .order(:display_name)

      scope.map do |donor|
        {
          donor: donor,
          last_donation_at: donor.attributes["last_donation_at"],
          suppressed: donor.suppression_reason.present?,
          suppression_reason: donor.suppression_reason
        }
      end.then { |rows| { rule_set: rule_set.version, interval_days: rule_set.donation_interval_days, rows: rows } }
    end
  end
end
