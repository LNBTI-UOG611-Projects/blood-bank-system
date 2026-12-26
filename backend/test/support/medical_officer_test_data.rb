# Builders for Medical Officer tests. Users are made here (not in users.yml) so other tests' counts stay the same.
module MedicalOfficerTestData
  PASSWORD = "Synthetic#2026".freeze

  def officer(bank = institutions(:colombo_bank))
    @officers ||= {}
    @officers[bank.id] ||= User.create!(email: "officer#{bank.id}@bbms.test", full_name: "Test Medical Officer",
                                        role: "medical_officer", institution: bank, password: PASSWORD)
  end

  def camp_manager(bank = institutions(:colombo_bank))
    @camp_managers ||= {}
    @camp_managers[bank.id] ||= User.create!(email: "campmanager#{bank.id}@bbms.test", full_name: "Test Camp Manager",
                                             role: "camp_manager", institution: bank, password: PASSWORD)
  end

  def make_camp(bank: institutions(:colombo_bank), status: "pending_approval", starts_in: 5.days, name: "Test camp")
    starts = Time.current + starts_in
    attrs = { blood_bank: bank, name: name, managed_by: camp_manager(bank).id, venue: "Community hall",
              district: "Colombo", starts_at: starts, ends_at: starts + 6.hours, status: status, expected_donors: 60 }
    attrs.merge!(approved_by: officer(bank).id, approved_at: Time.current) if %w[published completed].include?(status)
    BloodCamp.create!(attrs)
  end
end
