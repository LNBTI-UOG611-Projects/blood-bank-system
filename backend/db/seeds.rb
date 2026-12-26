# Synthetic demo data (PRD FR-06). Safe to run many times: rails db:seed
# Every person and institution here is fictional.

abort "Seeds are for development only." if Rails.env.production?

SEED_PASSWORD = ENV.fetch("SEED_PASSWORD", "Synthetic#2026")

# ---------- Institutions (2 banks + 2 hospitals, for AC-03 isolation tests) ----------
def seed_institution(name, kind, district:, phone:, bank_type: nil)
  inst = Institution.find_or_initialize_by(name: name)
  inst.kind = kind if inst.new_record?
  inst.assign_attributes(district: district, phone: phone, bank_type: bank_type, active: true)
  inst.save!
  inst
end

colombo_bank     = seed_institution("Colombo Blood Bank (synthetic)",       "blood_bank",
                                    district: "Colombo", phone: "0110000001", bank_type: "national_centre")
kandy_bank       = seed_institution("Kandy Blood Bank (synthetic)",         "blood_bank",
                                    district: "Kandy",   phone: "0810000001", bank_type: "cluster_centre")
colombo_hospital = seed_institution("Colombo General Hospital (synthetic)", "hospital",
                                    district: "Colombo", phone: "0110000002")
kandy_hospital   = seed_institution("Kandy Teaching Hospital (synthetic)",  "hospital",
                                    district: "Kandy",   phone: "0810000002")

# ---------- Which bank each hospital may request from (FR-25) ----------
[[colombo_hospital, colombo_bank], [kandy_hospital, kandy_bank]].each do |hospital, bank|
  HospitalBankLink.find_or_create_by!(hospital: hospital, blood_bank: bank) { |link| link.active = true }
end

# ---------- Users: one per role, plus extras for later tests ----------
def seed_user(email, role, full_name, institution = nil)
  user = User.find_or_initialize_by(email: email)
  user.assign_attributes(full_name: full_name, role: role, institution: institution, active: true)
  user.password = SEED_PASSWORD if user.new_record?   # never reset an existing password
  user.save!
  user
end

seed_user("admin@bbms.test",       "admin",              "Synthetic Admin")
seed_user("donor@bbms.test",       "donor",              "Synthetic Donor")
seed_user("sponsor@bbms.test",     "sponsor",            "Synthetic Sponsor")
seed_user("requester@bbms.test",   "hospital_requester", "Synthetic Hospital Requester", colombo_hospital)
seed_user("officer@bbms.test",     "medical_officer",    "Synthetic Medical Officer",    colombo_bank)
seed_user("technician@bbms.test",  "technician",         "Synthetic Technician",         colombo_bank)
seed_user("campmanager@bbms.test", "camp_manager",       "Synthetic Camp Manager",       colombo_bank)
seed_user("bankmanager@bbms.test", "bank_manager",       "Synthetic Bank Manager",       colombo_bank)

# The sponsor screens need a sponsor record next to the user account (FR-11)
Sponsor.find_or_create_by!(user: User.find_by!(email: "sponsor@bbms.test")) do |sponsor|
  sponsor.assign_attributes(sponsor_type: "organisation", organisation_name: "Synthetic Sponsor Organisation",
                            contact_person: "Synthetic Sponsor", phone: "0110000099")
end

# Extras: second technician (two-person issue rule) and second scopes (AC-03)
seed_user("technician2@bbms.test",       "technician",         "Synthetic Technician 2",       colombo_bank)
seed_user("kandy.technician@bbms.test",  "technician",         "Synthetic Kandy Technician",   kandy_bank)
seed_user("kandy.requester@bbms.test",   "hospital_requester", "Synthetic Kandy Requester",    kandy_hospital)

# A disabled account, to prove disabled users cannot log in (FR-01, AC-01)
disabled = seed_user("disabled@bbms.test", "donor", "Synthetic Disabled Donor")
disabled.disable! if disabled.active?

# ---------- Synthetic operational rules, version 1 (FR-16, FR-45) ----------
# Blood units need an active rule set from day one. Only created when there is none yet,
# so a version the Admin activated later is never overwritten.
unless RuleSet.exists?
  admin = User.find_by!(email: "admin@bbms.test")
  RuleSet.create!(version: 1, label: "Synthetic rules v1", settings: RuleSet::DEFAULT_SETTINGS,
                  status: "active", created_by: admin.id, activated_by: admin.id, activated_at: Time.current)
end
puts "Active rule set: v#{RuleSet.active_set&.version || 'NONE'}"

# Demo data for the Blood Bank Manager screens is separate: rails demo:seed (remove: rails demo:clear)

puts "Seeded #{Institution.count} institutions, #{HospitalBankLink.count} hospital-bank links and #{User.count} users."
User.order(:role, :email).each do |u|
  status = u.active? ? "active" : "DISABLED"
  puts format("  %-20s %-28s %-9s %s", u.role, u.email, status, u.institution&.name)
end
