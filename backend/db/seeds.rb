# Synthetic demonstration data only (FR-06, AC-23). No real people, patients,
# screening results or institutions. Every account uses the password below.
#
#   bin/rails db:seed            (or db:reset to start over)
#
# Two blood banks and two hospitals exist so institution isolation can be shown (AC-03).

PASSWORD = "Synthetic#2026"
abort("Refusing to seed production.") if Rails.env.production?

ApplicationRecord.transaction do
  puts "Seeding synthetic BBMS data…"

  bank_a = Institution.find_or_create_by!(kind: "blood_bank", name: "Synthetic Blood Bank A (Colombo)") { |i| i.district = "Colombo" }
  bank_b = Institution.find_or_create_by!(kind: "blood_bank", name: "Synthetic Blood Bank B (Kandy)") { |i| i.district = "Kandy" }
  hosp_1 = Institution.find_or_create_by!(kind: "hospital", name: "Synthetic General Hospital 1") { |i| i.district = "Colombo" }
  hosp_2 = Institution.find_or_create_by!(kind: "hospital", name: "Synthetic District Hospital 2") { |i| i.district = "Kandy" }
  ServiceLink.find_or_create_by!(blood_bank: bank_a, hospital: hosp_1)
  ServiceLink.find_or_create_by!(blood_bank: bank_b, hospital: hosp_2)

  rules = RuleSet.find_or_create_by!(version: "SYN-2026.1") do |r|
    r.label = "Synthetic prototype rules v1"
    r.values = {
      "shelf_life_days" => { "WholeBlood" => 35, "RedCells" => 42, "Platelets" => 5, "Plasma" => 365 },
      "donation_interval_days" => 120,
      "near_expiry_days" => 5,
      "low_stock_threshold" => 3
    }
  end

  user = lambda do |email, name, role, inst = nil|
    User.find_or_create_by!(email: email) do |u|
      u.full_name = name
      u.role = role
      u.institution = inst
      u.password = PASSWORD
    end
  end

  admin = user.("admin@bbms.test", "Synthetic Admin", "admin")
  rules.activate!(actor: admin) unless rules.active?

  staff = {}
  [[bank_a, "a"], [bank_b, "b"]].each do |bank, s|
    staff[s] = {
      mo:    user.("mo.#{s}@bbms.test", "Dr. Synthetic MO #{s.upcase}", "medical_officer", bank),
      tech1: user.("tech1.#{s}@bbms.test", "Synthetic Technician #{s.upcase}1", "technician", bank),
      tech2: user.("tech2.#{s}@bbms.test", "Synthetic Technician #{s.upcase}2", "technician", bank),
      camp:  user.("camp.#{s}@bbms.test", "Synthetic Camp Manager #{s.upcase}", "camp_manager", bank),
      mgr:   user.("manager.#{s}@bbms.test", "Synthetic Bank Manager #{s.upcase}", "bank_manager", bank)
    }
  end
  req_1 = user.("requester.h1@bbms.test", "Synthetic Requester H1", "hospital_requester", hosp_1)
  user.("requester.h2@bbms.test", "Synthetic Requester H2", "hospital_requester", hosp_2)

  # Donors (phone numbers ending in 0 simulate a gateway failure).
  groups = %w[O+ A+ B+ O- AB+ A- B- O+ A+ O+]
  donors = groups.each_with_index.map do |g, i|
    u = user.("donor#{i + 1}@bbms.test", "Synthetic Donor #{i + 1}", "donor")
    Donor.find_or_create_by!(user: u) do |d|
      d.display_name = u.full_name
      d.blood_group = g
      d.phone = format("+94 70 000 %04d", i + 11)
      d.email = u.email
      d.home_bank = i.even? ? bank_a : bank_b
      d.consent_source = "synthetic seed"
      d.consent_recorded_at = Time.current
      d.do_not_contact = (i == 3)
      d.communication_preference = (i == 5 ? "none" : "sms")
    end
  end

  # Bank A donors with no recent donation, so the Medical Officer's candidate
  # list has rows to review (one opted out to show suppression).
  [["Synthetic Lapsed Donor 1", "O+", false], ["Synthetic Lapsed Donor 2", "A+", false],
   ["Synthetic Lapsed Donor 3", "O+", true], ["Synthetic Lapsed Donor 4", "B+", false]].each_with_index do |(name, group, opted_out), i|
    Donor.find_or_create_by!(display_name: name) do |d|
      d.blood_group = group
      d.phone = format("+94 71 000 %04d", i + 21)
      d.home_bank = bank_a
      d.consent_source = "synthetic seed"
      d.consent_recorded_at = Time.current
      d.do_not_contact = opted_out
    end
  end

  sponsor_user = user.("sponsor@bbms.test", "Synthetic Sponsor Contact", "sponsor")
  sponsor = Sponsor.find_or_create_by!(user: sponsor_user) { |s| s.display_name = "Synthetic Refreshments Ltd" }

  # Camps across the lifecycle.
  camp = lambda do |bank, name, status, days|
    Camp.find_or_create_by!(name: name) do |c|
      c.blood_bank = bank
      c.starts_at = days.days.from_now.change(hour: 9)
      c.ends_at = days.days.from_now.change(hour: 15)
      c.location = "Synthetic Community Hall, #{bank.district}"
      c.capacity = 60
      c.status = status
      c.created_by = staff[bank == bank_a ? "a" : "b"][:camp]
    end
  end
  published = camp.(bank_a, "Synthetic Camp — Colombo Central", "Published", 10)
  camp.(bank_a, "Synthetic Camp — Awaiting approval", "PendingApproval", 20)
  camp.(bank_a, "Synthetic Camp — Draft", "Draft", 30)
  camp.(bank_b, "Synthetic Camp — Kandy Lake", "Published", 12)
  CampRegistration.find_or_create_by!(camp: published, donor: donors[0])
  SponsorshipOffer.find_or_create_by!(sponsor: sponsor, camp: published) do |o|
    o.description = "Refreshments for donors (synthetic)"
    o.quantity_detail = "200 drink packs"
    o.delivery_detail = "Delivered on camp morning"
  end

  # Inventory for bank A: units in every interesting state.
  tech = staff["a"][:tech1]
  if BloodUnit.where(blood_bank: bank_a).none?
    unit_no = 0
    make = lambda do |donor, component, screening, collected_days_ago|
      donation = Donation.create!(blood_bank: bank_a, donor: donor, collected_at: collected_days_ago.days.ago, recorded_by: tech)
      donation.screening_events.create!(status: "Pending", scenario_reference: "seed", recorded_by: tech, recorded_at: Time.current)
      unit_no += 1
      unit = Inventory::RegisterUnit.call(
        donation: donation, actor: tech,
        attrs: { unit_code: format("SYN-A-%05d", unit_no), blood_group: donor.blood_group,
                 component: component, volume_ml: 450, location: "Fridge 1" }
      )
      Inventory::RecordScreening.call(donation: donation, actor: tech, status: screening, scenario_reference: "SYN-SCENARIO-#{screening.upcase}") unless screening == "Pending"
      unit
    end

    a_donors = donors.select { |d| d.home_bank == bank_a && d.blood_group }
    6.times { |i| make.(a_donors[i % a_donors.size], "RedCells", "Passed", 2 + i) }
    make.(a_donors[0], "RedCells", "Passed", 40)          # near expiry
    make.(a_donors[1], "Platelets", "Passed", 1)
    make.(a_donors[2], "RedCells", "Pending", 0)          # awaiting status
    make.(a_donors[3], "RedCells", "Failed", 3)           # quarantined
  end

  # Hospital requests.
  if HospitalRequest.none?
    Requests::Submit.call(requester: req_1, attrs: { blood_bank_id: bank_a.id, blood_group: "O+", component: "RedCells",
                                                    quantity_requested: 2, urgency: "High", reference_code: "WARD-7-REQ-01" })
    Requests::Submit.call(requester: req_1, attrs: { blood_bank_id: bank_a.id, blood_group: "A+", component: "RedCells",
                                                    quantity_requested: 1, urgency: "Standard", note: "Scheduled theatre list" })
  end

  puts "Done. Sign in with any *@bbms.test account and password #{PASSWORD}"
end
