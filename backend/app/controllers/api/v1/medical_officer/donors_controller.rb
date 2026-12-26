module Api
  module V1
    module MedicalOfficer
      # FR-07 (officer part): search and review donor records. Donors are shared by every bank.
      # Kept in this controller (not in the Donor model) so Nayanajith's donor files never conflict.
      class DonorsController < BaseController
        STATUSES = %w[active deferred inactive].freeze

        # The last COMPLETED donation, and whether a deferral is active today (Sri Lanka date)
        LAST_DONATION = "(SELECT MAX(d.collected_at) FROM donations d WHERE d.donor_id = donors.id AND d.status = 'completed')".freeze
        ACTIVE_DEFERRAL = "EXISTS (SELECT 1 FROM donor_deferrals f WHERE f.donor_id = donors.id " \
                          "AND f.start_date <= :today AND (f.end_date IS NULL OR f.end_date >= :today))".freeze

        # GET /api/v1/medical_officer/donors?q=DN-00218&blood_group=O-&district=Colombo&status=deferred&page=1
        #   q: name, phone (6+ digits), or donor ID ("DN-00218" or "218")
        #   status: active (and not deferred) | deferred (deferral active today) | inactive
        def index
          # Count first, THEN add the two extra columns to this page's rows only:
          # COUNT(...) cannot include "AS" columns (PG::SyntaxError)
          rows, meta = paged(filtered(::Donor.all).order(id: :desc))
          rows = rows.select("donors.*", "#{LAST_DONATION} AS last_donation_at", "#{deferral_sql} AS deferred_now")
          render json: {
            donors: rows.map { |d| row_json(d) },
            meta: meta.merge(registered: ::Donor.count),
            districts: ::Donor.distinct.order(:district).pluck(:district)
          }
        end

        # GET /api/v1/medical_officer/donors/:id — the panel and the full history
        def show
          render json: { donor: detail_json(::Donor.find(params[:id])) }
        end

        # PATCH /api/v1/medical_officer/donors/:id
        #   { "donor": { "phone": "0771234567", "do_not_contact": true }, "reason": "Donor phoned to opt out" }
        def update
          donor = Donors::UpdateRecord.call!(actor: current_user, donor: ::Donor.find(params[:id]), attrs: update_params,
                                             reason: params[:reason], ip: request.remote_ip)
          render json: { donor: detail_json(donor) }
        end

        private

        # Unknown keys (sms_consent, blood_group …) are dropped; an empty change gives "Nothing changed" (422)
        def update_params
          params.fetch(:donor, {}).permit(*Donors::UpdateRecord::FIELDS)
        end

        def today = Date.current

        def deferral_sql = ::Donor.sanitize_sql_array([ACTIVE_DEFERRAL, { today: today }])

        def filtered(donors)
          q = params[:q].to_s.strip
          compact = q.delete(" ") # "077 456 1290" → "0774561290" (names keep their spaces)
          if (id = compact[/\ADN-?0*(\d{1,9})\z/i, 1])            # "DN-00218" → that donor only
            donors = donors.where(id: id.to_i)
          elsif compact.match?(/\A\d{6,}\z/)                         # 6+ digits → part of a phone number
            donors = donors.where("donors.phone LIKE ?", "%#{compact}%")
          elsif compact.match?(/\A\d{1,5}\z/)                        # a short number → donor ID
            donors = donors.where(id: compact.to_i)
          elsif q.present?
            like = "%#{::Donor.sanitize_sql_like(q)}%"
            donors = donors.where("donors.full_name ILIKE :like OR donors.phone LIKE :like", like: like)
          end
          donors = donors.where(blood_group: params[:blood_group]) if BloodTypes::GROUPS.include?(params[:blood_group])
          donors = donors.where(district: params[:district]) if params[:district].present?
          case params[:status]
          when "inactive" then donors.where(status: "inactive")
          when "deferred" then donors.where(status: "active").where(deferral_sql)
          when "active" then donors.where(status: "active").where.not(deferral_sql)
          else donors
          end
        end

        def donor_code(donor) = format("DN-%05d", donor.id)

        # inactive wins (record closed), then an active deferral, then active
        def status_of(donor, deferred)
          return "inactive" if donor.status == "inactive"

          deferred ? "deferred" : "active"
        end

        def row_json(d)
          {
            id: d.id, donor_code: donor_code(d), full_name: d.full_name, blood_group: d.blood_group, district: d.district,
            last_donation_at: d.last_donation_at, status: status_of(d, d.deferred_now),
            sms_consent: d.sms_consent, do_not_contact: d.do_not_contact, callup_suppressed: d.callup_suppressed
          }
        end

        def detail_json(donor)
          donations = Donation.where(donor_id: donor.id).includes(:blood_bank, :camp).order(collected_at: :desc)
          completed = donations.select { |d| d.status == "completed" }
          last = completed.first&.collected_at
          deferrals = DonorDeferral.where(donor_id: donor.id).includes(:recorder).order(start_date: :desc)
          rules = RuleSet.active_set
          interval = rules&.donation_interval_days

          donor.as_api_json.merge(
            donor_code: donor_code(donor),
            callup_suppressed: donor.callup_suppressed,
            status: status_of(donor, deferrals.any?(&:active?)),
            donations_count: completed.size,
            last_donation_at: last,
            # A date for planning call-ups only, from the synthetic rule set. NOT a clinical decision (PRD A-5).
            # nil when there is no donation yet or no active rule set (fail closed).
            next_eligible_on: last && interval ? (last.in_time_zone.to_date + interval) : nil,
            donation_interval_days: interval,
            deferrals: deferrals.map do |f|
              { id: f.id, category_code: f.category_code, start_date: f.start_date, end_date: f.end_date,
                active: f.active?(today), recorded_by_name: f.recorder&.full_name }
            end,
            history: donations.first(20).map do |d|
              { id: d.id, collected_at: d.collected_at, blood_bank_name: d.blood_bank&.name, camp_name: d.camp&.name,
                volume_ml: d.volume_ml, status: d.status, precheck_outcome: d.precheck_outcome }
            end
          )
        end
      end
    end
  end
end
