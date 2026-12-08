// DEVELOPMENT ONLY: the synthetic accounts created by backend/db/seeds.rb (PRD FR-06).
// The login page shows these only when running `npm run dev`, never in a production build.

export const DEMO_PASSWORD = "Synthetic#2026";

export const DEMO_ACCOUNTS = [
  { role: "admin", email: "admin@bbms.test" },
  { role: "donor", email: "donor@bbms.test" },
  { role: "sponsor", email: "sponsor@bbms.test" },
  { role: "hospital_requester", email: "requester@bbms.test" },
  { role: "medical_officer", email: "officer@bbms.test" },
  { role: "technician", email: "technician@bbms.test" },
  { role: "camp_manager", email: "campmanager@bbms.test" },
  { role: "bank_manager", email: "bankmanager@bbms.test" },
];
