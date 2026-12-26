module Api
  module V1
    module MedicalOfficer
      # FR-36 / AC-18: "Find eligible donors" = candidates for the officer to REVIEW for a call-up.
      # The list never decides final eligibility (PRD glossary); the screen says so.
      class CandidatesController < BaseController
        # GET /api/v1/medical_officer/candidates?blood_group=O-&district=Colombo&last_before=2026-07-10&page=1
        #   last_before (optional): only donors whose last donation is before this date.
        #   It can only make the rule stricter; a later date is ignored.
        def index
          result = Campaigns::Candidates.call(blood_group: group_param, district: params[:district].presence, last_before: date_param)
          rows, meta = paged(Campaigns::Candidates.ordered(result.donors))
          rows = Campaigns::Candidates.with_columns(rows)

          render json: {
            candidates: rows.map { |d| candidate_json(d) },
            meta: meta,
            cutoff: result.cutoff,
            rule_set: { id: result.rule_set.id, version: result.rule_set.version,
                        donation_interval_days: result.rule_set.donation_interval_days },
            excluded: result.excluded,
            districts: ::Donor.distinct.order(:district).pluck(:district)
          }
        end

        private

        def group_param
          BloodTypes::GROUPS.include?(params[:blood_group]) ? params[:blood_group] : nil
        end

        def date_param
          Date.iso8601(params[:last_before]) if params[:last_before].present?
        rescue Date::Error
          raise ServiceError.new("Last donation before must be a date (YYYY-MM-DD)", field: :last_before)
        end

        # Only what a call-up needs to be reviewed: a masked phone (077 ••• 4521), no date of birth or anything medical
        def candidate_json(d)
          { id: d.id, donor_code: format("DN-%05d", d.id), full_name: d.full_name, blood_group: d.blood_group,
            phone_masked: mask_phone(d.phone),
            district: d.district, last_donation_at: d.last_donation_at, donations_count: d.donations_count.to_i }
        end
      end
    end
  end
end
