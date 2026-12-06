# Builds a small synthetic world: two banks, two hospitals, every role, and
# helpers to create units in a known state. Synthetic data only (AC-23).
module World
  PASSWORD = "Synthetic#2026"

  def world
    @world ||= build_world
  end

  def build_world
    bank_a = Institution.create!(kind: "blood_bank", name: "Test Bank A")
    bank_b = Institution.create!(kind: "blood_bank", name: "Test Bank B")
    hosp_1 = Institution.create!(kind: "hospital", name: "Test Hospital 1")
    hosp_2 = Institution.create!(kind: "hospital", name: "Test Hospital 2")
    ServiceLink.create!(blood_bank: bank_a, hospital: hosp_1)
    ServiceLink.create!(blood_bank: bank_b, hospital: hosp_2)
    rules = RuleSet.create!(version: "TEST-1", label: "Test rules", active: true, values: {
      "shelf_life_days" => { "WholeBlood" => 35, "RedCells" => 42, "Platelets" => 5, "Plasma" => 365 },
      "donation_interval_days" => 120, "near_expiry_days" => 5, "low_stock_threshold" => 3
    })

    mk = ->(role, inst = nil, tag = role) {
      User.create!(email: "#{tag}@test.bbms", full_name: tag.to_s.titleize, role: role, institution: inst, password: PASSWORD)
    }
    donor_user = mk.("donor")
    donor = Donor.create!(user: donor_user, display_name: "Donor One", blood_group: "O+", phone: "+94 70 000 0011",
                          home_bank: bank_a, consent_source: "test", consent_recorded_at: Time.current)
    sponsor_user = mk.("sponsor")
    sponsor = Sponsor.create!(user: sponsor_user, display_name: "Sponsor Org")

    {
      bank_a: bank_a, bank_b: bank_b, hosp_1: hosp_1, hosp_2: hosp_2, rules: rules,
      donor_user: donor_user, donor: donor, sponsor_user: sponsor_user, sponsor: sponsor,
      admin: mk.("admin"),
      mo: mk.("medical_officer", bank_a, "mo"),
      tech1: mk.("technician", bank_a, "tech1"),
      tech2: mk.("technician", bank_a, "tech2"),
      tech_b: mk.("technician", bank_b, "tech_b"),
      camp_mgr: mk.("camp_manager", bank_a, "camp_mgr"),
      manager: mk.("bank_manager", bank_a, "manager"),
      requester: mk.("hospital_requester", hosp_1, "requester"),
      requester_2: mk.("hospital_requester", hosp_2, "requester_2")
    }
  end

  # Creates a donation + unit and applies a screening status.
  def make_unit(screening: "Passed", group: "O+", component: "RedCells", collected_at: 1.day.ago,
                bank: world[:bank_a], tech: world[:tech1], code: nil)
    @unit_seq = (@unit_seq || 0) + 1
    donation = Donation.create!(blood_bank: bank, donor: world[:donor], collected_at: collected_at, recorded_by: tech)
    donation.screening_events.create!(status: "Pending", scenario_reference: "t", recorded_by: tech, recorded_at: Time.current)
    unit = Inventory::RegisterUnit.call(donation: donation, actor: tech, attrs: {
      unit_code: code || format("T-%05d", @unit_seq), blood_group: group, component: component, volume_ml: 450, location: "F1"
    })
    Inventory::RecordScreening.call(donation: donation, actor: tech, status: screening, scenario_reference: "s") unless screening == "Pending"
    unit.reload
  end

  def make_request(qty: 2, urgency: "Standard", group: "O+", component: "RedCells", requester: world[:requester],
                   bank: world[:bank_a])
    Requests::Submit.call(requester: requester, attrs: { blood_bank_id: bank.id, blood_group: group, component: component,
                                                         quantity_requested: qty, urgency: urgency })
  end

  def reviewed_request(**kw)
    Requests::BeginReview.call(request: make_request(**kw), actor: world[:tech1])
  end
end
