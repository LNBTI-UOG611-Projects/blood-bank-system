# Synthetic DEMO data for the Blood Bank Manager screens, written into the REAL shared tables
# (donors, donations, blood_units, screening_events, blood_requests, reservations, blood_issues).
#
#   rails demo:seed    → removes old demo rows, then adds fresh ones (times are relative to "now")
#   rails demo:clear   → removes ONLY the demo rows; real data is never touched
#
# Why this way: the manager screens read the real tables with the real rules. When the Technician and
# Hospital features start writing real rows, nothing in the code changes — you just stop seeding demo rows.
#
# Every demo row can be recognised:
#   blood_units.unit_code       starts with "DEMO-"
#   blood_requests.reference_code starts with "DEMO-"
#   donors.full_name            starts with "Demo donor" (phone 0700000xxx, synthetic); their donor_deferrals too
#   screening_events.source_reference starts with "DEMO-"
# All values are synthetic and are NOT clinical advice (PRD A-5, FR-06).
module DemoData
  module BankManager
    UNIT_PREFIX = "DEMO-".freeze
    DONOR_PREFIX = "Demo donor".freeze
    HOUR = 3600
    DAY = 24 * HOUR

    # Blood group of each demo donor. Few O-/AB- donors on purpose → the low-stock warning shows.
    DONOR_GROUPS = %w[O+ A+ B+ O+ A+ B+ O+ A+ B+ AB+ A- B- O+ A+ AB+ O- B+ A- A+ O+].freeze

    # [days ago, bank]  — Colombo gets most, Kandy a few (to prove one bank never sees the other)
    DONATION_DAYS = [
      0, 0, 0, 1, 1, 2, 3, 3, 3, 4, 5, 5, 6, 6,                     # last 7 days → donation chart
      8, 9, 10, 11, 12, 13, 14, 16, 17, 18, 20, 21, 22, 24, 25, 27,
      28, 30, 31, 32, 34, 36, 38, 40, 41, 43, 44, 46, 48, 50, 53
    ].freeze
    KANDY_EVERY = 7 # every 7th donation is at the Kandy bank

    # Past donors for "Find eligible donors" (FR-36): their last donation was long ago, so they can be
    # call-up candidates. A few are left out on purpose, so the excluded counts have something to show.
    #   [blood group, district, [days ago of each completed donation], extra donor fields]
    PAST_DONORS = [
      ["O-", "Colombo", [160, 420], {}],
      ["O-", "Colombo", [210], {}],
      ["O-", "Gampaha", [135, 300, 520], {}],
      ["O-", "Colombo", [], {}],                              # never donated: a first-time candidate
      ["AB-", "Colombo", [190], {}],
      ["AB-", "Kandy", [260], {}],
      ["O-", "Colombo", [60], {}],                            # left out: donated too recently
      ["O-", "Colombo", [300], { sms_consent: false }],       # left out: no SMS consent
      ["AB-", "Colombo", [240], { callup_suppressed: true }]  # left out: call-ups paused
    ].freeze

    LOCATIONS = { "whole_blood" => "Fridge 2, shelf A", "red_cells" => "Fridge 1, shelf B",
                  "plasma" => "Freezer 1, rack 3", "platelets" => "Platelet agitator 1" }.freeze
    VOLUMES = { "whole_blood" => 450, "red_cells" => 280, "plasma" => 250, "platelets" => 60 }.freeze

    # Requests from the Colombo hospital to the Colombo bank, covering the queue states (PRD §5.3).
    #   reserve: active reservations, issue: confirmed issues, mins: minutes since it entered its tier
    REQUESTS = [
      { ref: "R01", urgency: "high",     group: "O-",  component: "red_cells",   qty: 2, status: "waiting_for_stock", mins: 25, ward: "ICU" },
      { ref: "R02", urgency: "high",     group: "A+",  component: "red_cells",   qty: 3, reserve: 2, mins: 50, ward: "Ward 7" },
      { ref: "R03", urgency: "standard", group: "B+",  component: "plasma",      qty: 2, reserve: 2, mins: 95, ward: "Ward 12", ending_soon: true },
      { ref: "R04", urgency: "standard", group: "O+",  component: "red_cells",   qty: 4, issue: 2, reserve: 1, mins: 26 * 60, ward: "Surgery 2" },
      { ref: "R05", urgency: "standard", group: "AB+", component: "platelets",   qty: 1, status: "submitted", mins: 10, ward: "Ward 3" },
      { ref: "R06", urgency: "standard", group: "O+",  component: "whole_blood", qty: 1, status: "under_review", mins: 130, ward: "Maternity" },
      { ref: "R07", urgency: "high",     group: "B+",  component: "red_cells",   qty: 1, reserve: 1, status: "cancellation_requested", mins: 40, ward: "ETU",
        cancellation_reason: "Ward no longer needs it (demo)" },
      { ref: "R08", urgency: "standard", group: "A+",  component: "plasma",      qty: 2, issue: 2, mins: 2 * 24 * 60, ward: "Ward 9" },
      { ref: "R09", urgency: "standard", group: "B+",  component: "plasma",      qty: 1, status: "rejected", mins: 3 * 24 * 60, ward: "Ward 1",
        rejection_reason: "Duplicate of another request (demo)" }
    ].freeze

    module_function

    # ------------------------------------------------------------------ the plan (plain Ruby, no database)
    # Builds every demo row as a simple hash. Pure Ruby on purpose, so it can be checked without Rails.
    #   rules: { expiry_days: { "red_cells" => 42, ... }, reservation_minutes: 30 }
    def plan(now:, rules:)
      p = { donors: [], donations: [], units: [], screening_events: [], requests: [], reservations: [], issues: [] }

      DONOR_GROUPS.each_with_index do |group, i|
        p[:donors] << { key: i, full_name: format("%s %02d", DONOR_PREFIX, i + 1), blood_group: group,
                        date_of_birth: "#{1975 + (i * 7 % 25)}-#{format('%02d', (i % 12) + 1)}-15",
                        sex: i.even? ? "male" : "female", phone: format("0700000%03d", i + 1),
                        district: i % KANDY_EVERY == 6 ? "Kandy" : "Colombo" }
      end

      serial = 0
      DONATION_DAYS.each_with_index do |days_ago, d|
        bank = (d % KANDY_EVERY == 6) ? :kandy : :colombo
        donor = p[:donors][d % DONOR_GROUPS.size]
        collected = now - (days_ago * DAY) - ((d % 5) + 1) * HOUR
        p[:donations] << { key: d, bank: bank, donor: donor[:key], collected_at: collected }

        components = d % 4 == 0 ? %w[whole_blood] : %w[red_cells plasma]
        components += %w[platelets] if days_ago <= 4 && d.odd?

        components.each do |component|
          serial += 1
          expires = collected + rules[:expiry_days].fetch(component) * DAY
          status, screening =
            if expires <= now then %w[expired passed]
            elsif days_ago.zero? then %w[pending_screening pending]
            elsif serial % 23 == 0 then %w[quarantined failed]
            else %w[available passed]
            end
          unit = { key: serial, bank: bank, donation: d, blood_group: donor[:blood_group], component_type: component,
                   unit_code: format("%s%s-%04d", UNIT_PREFIX, bank == :kandy ? "KBB" : "CBB", serial),
                   volume_ml: VOLUMES[component], collected_at: collected, expires_at: expires,
                   storage_location: LOCATIONS[component], screening_status: screening, status: status }
          if serial % 31 == 0 && status == "available" # one damaged bag, to show a discard
            unit.merge!(status: "discarded", discard_reason: "Bag seal damaged (demo)", discarded_at: collected + DAY)
          end
          p[:units] << unit
          if screening != "pending"
            p[:screening_events] << { unit: serial, status: screening, source_reference: "DEMO-SCN-#{serial}",
                                      recorded_at: [collected + 6 * HOUR, now].min }
          end
        end
      end

      REQUESTS.each_with_index do |spec, i|
        tier_at = now - spec[:mins] * 60
        req = { key: i, ref: "DEMO-#{spec[:ref]}", urgency: spec[:urgency], blood_group: spec[:group],
                component_type: spec[:component], quantity_requested: spec[:qty], tier_entered_at: tier_at,
                created_at: tier_at, ward: spec[:ward], status: spec[:status], quantity_reserved: 0, quantity_issued: 0,
                rejection_reason: spec[:rejection_reason], cancellation_reason: spec[:cancellation_reason] }

        (spec[:issue] || 0).times do |n|
          unit = take_unit(p, spec)
          unit[:status] = "issued"
          reserved_at = tier_at + (20 + n) * 60
          p[:reservations] << { key: p[:reservations].size, request: i, unit: unit[:key], reserved_at: reserved_at,
                                expires_at: reserved_at + rules[:reservation_minutes] * 60, status: "issued" }
          p[:issues] << { request: i, unit: unit[:key], reservation: p[:reservations].last[:key],
                          initiated_at: reserved_at + 5 * 60, confirmed_at: reserved_at + 8 * 60 }
          req[:quantity_issued] += 1
        end

        (spec[:reserve] || 0).times do |n|
          unit = take_unit(p, spec)
          unit[:status] = "reserved"
          minutes_ago = spec[:ending_soon] && n.zero? ? rules[:reservation_minutes] - 6 : 4 + n * 3
          reserved_at = now - minutes_ago * 60
          p[:reservations] << { key: p[:reservations].size, request: i, unit: unit[:key], reserved_at: reserved_at,
                                expires_at: reserved_at + rules[:reservation_minutes] * 60, status: "active" }
          req[:quantity_reserved] += 1
        end

        req[:status] ||= derived_status(req)
        p[:requests] << req
      end
      p
    end

    # The soonest-expiring available Colombo unit of the right kind (FEFO, FR-19)
    def take_unit(plan, spec)
      unit = plan[:units].select do |u|
        u[:bank] == :colombo && u[:status] == "available" &&
          u[:blood_group] == spec[:group] && u[:component_type] == spec[:component]
      end.min_by { |u| [u[:expires_at], u[:key]] }
      unit || raise("Demo plan: no available #{spec[:group]} #{spec[:component]} unit for #{spec[:ref]}")
    end

    # Same rule as BloodRequest#allocation_status (kept here so the plan works without Rails)
    def derived_status(req)
      return "fulfilled" if req[:quantity_issued] >= req[:quantity_requested]
      return "partially_issued" if req[:quantity_issued].positive?
      return "waiting_for_stock" if req[:quantity_reserved].zero?

      req[:quantity_reserved] == req[:quantity_requested] ? "reserved" : "partially_reserved"
    end

    # ------------------------------------------------------------------ writing to the database
    def seed!(out: $stdout)
      people = find_people!
      rules = RuleSet.current!
      now = Time.current
      p = plan(now: now, rules: { expiry_days: rules.settings["expiry_days"], reservation_minutes: rules.reservation_minutes })

      ActiveRecord::Base.transaction do
        clear!(out: nil)

        # Most demo donors agreed to SMS; a few opted out or are suppressed, so call-up filters have something to skip
        donors = p[:donors].to_h do |d|
          consent = d[:key] % 6 != 5
          [d[:key], Donor.create!(d.except(:key).merge(
            status: "active", sms_consent: consent, consent_source: consent ? "staff_form" : nil,
            consent_at: consent ? now - 30.days : nil, do_not_contact: d[:key] == 7,
            opted_out_at: d[:key] == 7 ? now - 3.days : nil, callup_suppressed: d[:key] == 13
          ))]
        end

        # Past donors (Demo donor 21, 22 …) with old donations at the Colombo bank
        colombo_bank = people[:colombo]
        PAST_DONORS.each_with_index do |(group, district, days, extra), i|
          n = DONOR_GROUPS.size + i + 1
          consent = extra.fetch(:sms_consent, true)
          donor = Donor.create!(full_name: format("%s %02d", DONOR_PREFIX, n), blood_group: group, district: district,
                                date_of_birth: "#{1970 + (n * 3 % 30)}-0#{(n % 9) + 1}-10", sex: n.even? ? "male" : "female",
                                phone: format("0700000%03d", n), status: "active",
                                sms_consent: consent, consent_source: consent ? "staff_form" : nil, consent_at: consent ? now - 400.days : nil,
                                callup_suppressed: extra.fetch(:callup_suppressed, false))
          days.each do |d|
            Donation.create!(donor: donor, blood_bank: colombo_bank[:bank], collected_by: colombo_bank[:technician].id,
                             collected_at: now - d.days, precheck_outcome: "passed", volume_ml: 450, status: "completed")
          end
        end

        # Two demo deferrals (FR-23): Demo donor 03 is deferred now, Demo donor 05 had one that ended.
        # Synthetic codes only. Real deferrals are recorded by technicians.
        recorder = people[:colombo][:technician].id
        DonorDeferral.create!(donor: donors[2], recorded_by: recorder, category_code: "temporary",
                              start_date: Date.current - 5, end_date: Date.current + 25)
        DonorDeferral.create!(donor: donors[4], recorded_by: recorder, category_code: "travel",
                              start_date: Date.current - 120, end_date: Date.current - 60)

        donations = p[:donations].to_h do |d|
          bank = people[d[:bank]]
          [d[:key], Donation.create!(donor: donors[d[:donor]], blood_bank: bank[:bank], collected_by: bank[:technician].id,
                                     collected_at: d[:collected_at], precheck_outcome: "passed", volume_ml: 450, status: "completed")]
        end

        units = p[:units].to_h do |u|
          bank = people[u[:bank]]
          attrs = u.except(:key, :bank, :donation).merge(donation: donations[u[:donation]], blood_bank: bank[:bank],
                                                         rule_set: rules, created_by: bank[:technician].id)
          attrs[:discarded_by] = bank[:technician].id if u[:status] == "discarded"
          [u[:key], BloodUnit.create!(attrs)]
        end

        p[:screening_events].each do |e|
          unit = units[e[:unit]]
          ScreeningEvent.create!(blood_unit: unit, status: e[:status], source_reference: e[:source_reference],
                                 recorded_by: unit.created_by, recorded_at: e[:recorded_at])
        end

        colombo = people[:colombo]
        requests = p[:requests].to_h do |r|
          [r[:key], BloodRequest.create!(
            hospital: colombo[:hospital], blood_bank: colombo[:bank], requested_by: colombo[:requester].id,
            reference_code: r[:ref], ward: r[:ward], blood_group: r[:blood_group], component_type: r[:component_type],
            quantity_requested: r[:quantity_requested], quantity_reserved: r[:quantity_reserved],
            quantity_issued: r[:quantity_issued], urgency: r[:urgency], tier_entered_at: r[:tier_entered_at],
            status: r[:status], created_at: r[:created_at], rejection_reason: r[:rejection_reason],
            cancellation_reason: r[:cancellation_reason], note: "Synthetic demo request"
          )]
        end

        reservations = p[:reservations].to_h do |r|
          [r[:key], Reservation.create!(blood_request: requests[r[:request]], blood_unit: units[r[:unit]],
                                        reserved_by: colombo[:technician].id, reserved_at: r[:reserved_at],
                                        expires_at: r[:expires_at], status: r[:status])]
        end

        p[:issues].each do |i|
          BloodIssue.create!(blood_request: requests[i[:request]], blood_unit: units[i[:unit]], reservation: reservations[i[:reservation]],
                             initiated_by: colombo[:technician].id, initiated_at: i[:initiated_at],
                             confirmed_by: colombo[:technician2].id, confirmed_at: i[:confirmed_at],
                             status: "confirmed", outcome: "Handed to hospital courier (demo)")
        end

        # One small request at Kandy, so scope tests have something the Colombo manager must NOT see
        kandy = people[:kandy]
        BloodRequest.create!(hospital: kandy[:hospital], blood_bank: kandy[:bank], requested_by: kandy[:requester].id,
                             reference_code: "DEMO-K01", ward: "Ward 2", blood_group: "O+", component_type: "red_cells",
                             quantity_requested: 1, urgency: "standard", status: "submitted", note: "Synthetic demo request")
      end

      out&.puts "Demo data added (rule set v#{rules.version}): #{p[:donors].size} donors, #{p[:donations].size} donations, " \
                "#{p[:units].size} units, #{p[:requests].size + 1} requests, #{p[:reservations].size} reservations, #{p[:issues].size} issues."
      p
    end

    # Deletes the demo rows and everything that was added TO them while trying the app (a unit made from a
    # demo donor's donation, a hold on a demo unit, a demo donor's camp booking …), children first.
    # Real requests are kept: if a demo unit was held for one, its "reserved" counter is corrected.
    def clear!(out: $stdout)
      donors = Donor.where("full_name LIKE ?", "#{DONOR_PREFIX}%")
      donations = Donation.where(donor_id: donors.select(:id))
      counts = {}
      ActiveRecord::Base.transaction do
        unit_ids = BloodUnit.where("unit_code LIKE ?", "#{UNIT_PREFIX}%")
                            .or(BloodUnit.where(donation_id: donations.select(:id))).pluck(:id)
        request_ids = BloodRequest.where("reference_code LIKE ?", "#{UNIT_PREFIX}%").pluck(:id)
        units = BloodUnit.where(id: unit_ids)
        requests = BloodRequest.where(id: request_ids)
        holds = Reservation.where(blood_unit_id: unit_ids).or(Reservation.where(blood_request_id: request_ids))
        real_requests = BloodRequest.where(id: holds.active.pluck(:blood_request_id) - request_ids).to_a
        real_units = BloodUnit.where(id: holds.active.pluck(:blood_unit_id) - unit_ids, status: "reserved").to_a

        counts[:issues] = BloodIssue.where(blood_unit_id: unit_ids).or(BloodIssue.where(blood_request_id: request_ids)).delete_all
        counts[:reservations] = holds.delete_all
        real_units.each { |unit| unit.update!(status: "available") }
        real_requests.each do |request|
          request.quantity_reserved = request.reservations.active.count
          request.status = request.allocation_status
          request.save!
        end
        counts[:screening_events] = ScreeningEvent.where(blood_unit_id: unit_ids).delete_all
        counts[:units] = units.delete_all
        counts[:requests] = requests.delete_all
        # Call-ups the officer sent to demo donors: their messages go first (foreign key), then any
        # call-up left with no messages at all, so a re-seed never fails after an SMS demo
        counts[:sms_messages] = SmsLog.where(donor_id: donors.select(:id)).delete_all
        counts[:sms_campaigns] = SmsCampaign.call_ups.where.not(id: SmsLog.select(:sms_campaign_id)).delete_all
        counts[:deferrals] = DonorDeferral.where(donor_id: donors.select(:id)).delete_all
        counts[:donations] = donations.delete_all
        counts[:bookings] = Appointment.where(donor_id: donors.select(:id)).delete_all
        counts[:donors] = donors.delete_all
      end
      out&.puts "Demo data removed: #{counts.map { |k, v| "#{v} #{k}" }.join(', ')}."
      counts
    end

    # The synthetic accounts from db/seeds.rb (run rails db:seed first)
    def find_people!
      %i[colombo kandy].to_h do |key|
        bank = Institution.find_by(name: key == :colombo ? "Colombo Blood Bank (synthetic)" : "Kandy Blood Bank (synthetic)")
        hospital = Institution.find_by(name: key == :colombo ? "Colombo General Hospital (synthetic)" : "Kandy Teaching Hospital (synthetic)")
        tech = User.find_by(email: key == :colombo ? "technician@bbms.test" : "kandy.technician@bbms.test")
        requester = User.find_by(email: key == :colombo ? "requester@bbms.test" : "kandy.requester@bbms.test")
        tech2 = User.find_by(email: "technician2@bbms.test")
        missing = { bank: bank, hospital: hospital, technician: tech, requester: requester, technician2: tech2 }.select { |_, v| v.nil? }.keys
        raise "Demo data needs the seed accounts (missing: #{missing.join(', ')}). Run: rails db:seed" if missing.any?

        [key, { bank: bank, hospital: hospital, technician: tech, technician2: tech2, requester: requester }]
      end
    end
  end
end
