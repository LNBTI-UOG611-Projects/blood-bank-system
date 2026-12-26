# Synthetic demo data for screens whose real data comes from teammates' features.
#   rails demo:seed    — fresh demo rows (old demo rows are removed first)
#   rails demo:clear   — remove ONLY the demo rows
namespace :demo do
  desc "Add synthetic demo data (units, requests, reservations, camps) for the manager and medical officer screens"
  task seed: :environment do
    abort "Demo data is for development only." if Rails.env.production?

    DemoData::BankManager.seed!
    DemoData::MedicalOfficer.seed!
  end

  desc "Remove the synthetic demo data (rows starting with DEMO- / 'Demo donor'); real data is kept"
  task clear: :environment do
    abort "Demo data is for development only." if Rails.env.production?

    DemoData::BankManager.clear!
    DemoData::MedicalOfficer.clear!
  end
end
