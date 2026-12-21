abort "Synthetic seeds are disabled in production." if Rails.env.production?

seed_password = ENV.fetch("SEED_PASSWORD", "Synthetic#2026")

def seed_institution(name:, kind:, district:, phone:, bank_type: nil)
  institution = Institution.find_or_initialize_by(name: name)
  institution.assign_attributes(
    kind: kind,
    district: district,
    phone: phone,
    bank_type: bank_type,
    active: true
  )
  institution.save!
  institution
end

def seed_user(email:, name:, role:, password:, institution: nil)
  user = User.find_or_initialize_by(email: email)
  user.assign_attributes(
    full_name: name,
    role: role,
    institution: institution,
    active: true
  )
  user.password = password if user.new_record?
  user.save!
  user
end

colombo_bank = seed_institution(
  name: "Synthetic Colombo Blood Bank",
  kind: "blood_bank",
  district: "Colombo",
  phone: "0110000001",
  bank_type: "national_centre"
)
kandy_bank = seed_institution(
  name: "Synthetic Kandy Blood Bank",
  kind: "blood_bank",
  district: "Kandy",
  phone: "0810000001",
  bank_type: "cluster_centre"
)
colombo_hospital = seed_institution(
  name: "Synthetic Colombo Teaching Hospital",
  kind: "hospital",
  district: "Colombo",
  phone: "0110000002"
)
kandy_hospital = seed_institution(
  name: "Synthetic Kandy Teaching Hospital",
  kind: "hospital",
  district: "Kandy",
  phone: "0810000002"
)

HospitalBankLink.find_or_create_by!(hospital: colombo_hospital, blood_bank: colombo_bank)
HospitalBankLink.find_or_create_by!(hospital: kandy_hospital, blood_bank: kandy_bank)

admin = seed_user(
  email: "admin@bbms.test",
  name: "Synthetic Administrator",
  role: "admin",
  password: seed_password
)
requester = seed_user(
  email: "requester@bbms.test",
  name: "Synthetic Colombo Requester",
  role: "hospital_requester",
  institution: colombo_hospital,
  password: seed_password
)
seed_user(
  email: "kandy.requester@bbms.test",
  name: "Synthetic Kandy Requester",
  role: "hospital_requester",
  institution: kandy_hospital,
  password: seed_password
)
technician = seed_user(
  email: "technician@bbms.test",
  name: "Synthetic Colombo Technician",
  role: "technician",
  institution: colombo_bank,
  password: seed_password
)
second_technician = seed_user(
  email: "technician2@bbms.test",
  name: "Synthetic Colombo Technician Two",
  role: "technician",
  institution: colombo_bank,
  password: seed_password
)
seed_user(
  email: "kandy.technician@bbms.test",
  name: "Synthetic Kandy Technician",
  role: "technician",
  institution: kandy_bank,
  password: seed_password
)

rule_set = RuleSet.find_or_initialize_by(version: 1)
rule_set.assign_attributes(
  label: "Synthetic development rules",
  settings: {},
  status: "active",
  creator: admin,
  activated_by: admin.id,
  activated_at: Time.zone.parse("2026-12-01 08:00")
)
rule_set.save!

BloodTypes::GROUPS.each_with_index do |blood_group, index|
  donor = Donor.find_or_initialize_by(phone: format("000000%04d", index + 1))
  donor.assign_attributes(
    full_name: "Synthetic Donor #{index + 1}",
    date_of_birth: Date.new(1990, 1, index + 1),
    sex: index.even? ? "female" : "male",
    blood_group: blood_group,
    district: "Colombo",
    status: "active"
  )
  donor.save!

  collected_at = Time.zone.parse("2026-12-01 09:00") + index.hours
  donation = Donation.find_or_initialize_by(
    donor: donor,
    blood_bank: colombo_bank,
    collected_at: collected_at
  )
  donation.assign_attributes(
    collector: technician,
    precheck_outcome: "passed",
    volume_ml: 450,
    status: "completed"
  )
  donation.save!

  unit_code = "SYN-CMB-#{blood_group.tr('+-', 'PN')}-RC"
  blood_unit = BloodUnit.find_or_initialize_by(unit_code: unit_code)
  blood_unit.assign_attributes(
    donation: donation,
    blood_bank: colombo_bank,
    blood_group: blood_group,
    component_type: "red_cells",
    volume_ml: 450,
    collected_at: collected_at,
    expires_at: Time.zone.parse("2027-01-31 09:00"),
    storage_location: "Synthetic shelf",
    screening_status: "passed",
    status: "available",
    rule_set: rule_set,
    creator: technician
  )
  blood_unit.save!

  screening = ScreeningEvent.find_or_initialize_by(
    blood_unit: blood_unit,
    source_reference: "SYNTHETIC-SEED-#{blood_unit.unit_code}"
  )
  unless screening.persisted?
    screening.assign_attributes(
      status: "passed",
      recorder: technician,
      recorded_at: collected_at + 2.hours
    )
    screening.save!
  end
end

# Extra exact-match candidates make both seeded requests demonstrable.
o_negative_donation = Donation.joins(:donor).find_by!(donors: { blood_group: "O-" })
a_positive_donation = Donation.joins(:donor).find_by!(donors: { blood_group: "A+" })

[
  [ "SYN-CMB-ON-RC-2", o_negative_donation, "O-", "red_cells", 450, "2027-01-30 09:00" ],
  [ "SYN-CMB-AP-PLT-1", a_positive_donation, "A+", "platelets", 60, "2026-12-28 09:00" ],
  [ "SYN-CMB-AP-PLT-2", a_positive_donation, "A+", "platelets", 60, "2026-12-29 09:00" ],
  [ "SYN-CMB-AP-PLT-3", a_positive_donation, "A+", "platelets", 60, "2026-12-30 09:00" ],
  [ "SYN-CMB-AP-PLT-4", a_positive_donation, "A+", "platelets", 60, "2026-12-31 09:00" ]
].each do |code, donation, group, component, volume, expiry|
  unit = BloodUnit.find_or_initialize_by(unit_code: code)
  unit.assign_attributes(
    donation: donation,
    blood_bank: colombo_bank,
    blood_group: group,
    component_type: component,
    volume_ml: volume,
    collected_at: donation.collected_at,
    expires_at: Time.zone.parse(expiry),
    storage_location: "Synthetic shelf",
    screening_status: "passed",
    status: "available",
    rule_set: rule_set,
    creator: technician
  )
  unit.save!
  event = ScreeningEvent.find_or_initialize_by(blood_unit: unit, source_reference: "SYNTHETIC-SEED-#{code}")
  unless event.persisted?
    event.assign_attributes(status: "passed", recorder: second_technician, recorded_at: donation.collected_at + 2.hours)
    event.save!
  end
end

seed_donor = Donor.order(:id).first
DonorDeferral.find_or_create_by!(
  donor: seed_donor,
  recorder: technician,
  category_code: "temporary_other",
  start_date: Date.new(2026, 10, 1),
  end_date: Date.new(2026, 10, 15)
)

[
  {
    reference_code: "WARD12-DEMO",
    ward: "Ward 12",
    blood_group: "O-",
    component_type: "red_cells",
    quantity_requested: 2,
    quantity_reserved: 0,
    urgency: "high",
    status: "submitted"
  },
  {
    reference_code: "ICU-DEMO",
    ward: "ICU",
    blood_group: "A+",
    component_type: "platelets",
    quantity_requested: 4,
    quantity_reserved: 0,
    urgency: "standard",
    status: "submitted"
  }
].each do |attributes|
  blood_request = BloodRequest.find_or_initialize_by(
    hospital: colombo_hospital,
    reference_code: attributes.fetch(:reference_code)
  )
  blood_request.assign_attributes(
    attributes.merge(
      blood_bank: colombo_bank,
      requester: requester,
      quantity_issued: 0,
      tier_entered_at: Time.zone.parse("2026-12-15 09:00"),
      needed_by: Time.zone.parse("2026-12-22 12:00"),
      note: "Synthetic operational request"
    )
  )
  blood_request.save!
end

puts "Seeded synthetic development data:"
puts "  Institutions: #{Institution.count}"
puts "  Users: #{User.count}"
puts "  Blood requests: #{BloodRequest.count}"
puts "  Available blood units: #{BloodUnit.available.count}"
puts "  Requester login: requester@bbms.test"
puts "  Password: set by SEED_PASSWORD (default is documented development-only value)"
