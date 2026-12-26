module Campaigns
  # FR-36 / FR-37 / AC-18: donors the Medical Officer may REVIEW for an SMS call-up.
  # This is a filter, not an eligibility decision: the officer confirms every recipient (PRD glossary).
  #
  #   result = Campaigns::Candidates.call(blood_group: "O-", district: "Colombo")
  #   result.donors    # relation: who may be contacted, oldest last donation first
  #   result.cutoff    # last donation must be before this date
  #   result.excluded  # { "no_consent" => 3, "deferred" => 1, ... } why others are left out (can overlap)
  #
  # A donor is a candidate only if ALL are true:
  #   1. record active                       4. call-ups not paused (callup_suppressed)
  #   2. SMS consent given                   5. no deferral active today
  #   3. not "do not contact"                6. never donated, or last completed donation before the cutoff
  # cutoff = today − the active rule set's donation interval, or an earlier date the officer picks.
  # No active rule set → no list at all (fail closed, FR-16).
  module Candidates
    Result = Struct.new(:donors, :cutoff, :rule_set, :excluded, keyword_init: true)

    LAST_DONATION = "(SELECT MAX(d.collected_at) FROM donations d WHERE d.donor_id = donors.id AND d.status = 'completed')".freeze
    DONATION_COUNT = "(SELECT COUNT(*) FROM donations d WHERE d.donor_id = donors.id AND d.status = 'completed')".freeze
    ACTIVE_DEFERRAL = "EXISTS (SELECT 1 FROM donor_deferrals f WHERE f.donor_id = donors.id " \
                      "AND f.start_date <= :today AND (f.end_date IS NULL OR f.end_date >= :today))".freeze

    module_function

    def call(blood_group: nil, district: nil, last_before: nil, today: Date.current)
      rules = RuleSet.current! # raises ServiceError when nothing is active
      cutoff = today - rules.donation_interval_days
      cutoff = [cutoff, last_before].min if last_before # the officer may only be STRICTER than the rule

      base = Donor.all
      base = base.where(blood_group: blood_group) if blood_group.present?
      base = base.where(district: district) if district.present?

      deferred = Donor.sanitize_sql_array([ACTIVE_DEFERRAL, { today: today }])
      # "before the cutoff day" = collected before 00:00 of that day, Sri Lanka time
      too_recent = Donor.sanitize_sql_array(["#{LAST_DONATION} >= ?", cutoff.in_time_zone.beginning_of_day])

      donors = base.where(status: "active", sms_consent: true, do_not_contact: false, callup_suppressed: false)
                   .where.not(deferred)
                   .where("#{LAST_DONATION} IS NULL OR NOT (#{too_recent})")

      excluded = {
        "inactive" => base.where(status: "inactive").count,
        "no_consent" => base.where(sms_consent: false).count,
        "do_not_contact" => base.where(do_not_contact: true).count,
        "paused" => base.where(callup_suppressed: true).count,
        "deferred" => base.where(deferred).count,
        "donated_recently" => base.where(too_recent).count
      }

      Result.new(donors: donors, cutoff: cutoff, rule_set: rules, excluded: excluded)
    end

    # The columns the candidates list shows, added after counting (COUNT cannot include "AS" columns)
    def with_columns(relation)
      relation.select("donors.*", "#{LAST_DONATION} AS last_donation_at", "#{DONATION_COUNT} AS donations_count")
    end

    # Oldest last donation first (they have waited longest), never-donated after them, then by id
    def ordered(relation)
      relation.order(Arel.sql("#{LAST_DONATION} ASC NULLS LAST"), :id)
    end
  end
end
