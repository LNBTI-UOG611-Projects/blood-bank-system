// Donor API calls (FR-10). MOCK VERSION until Amanda's shared migration is ready.
// When the real API exists, only this file changes. Synthetic data only.

const wait = (value) => new Promise((resolve) => setTimeout(() => resolve(value), 150));

// Only camps with status 'published' are visible to donors (schema).
const publishedCamps = [
  { id: 101, name: "Town Hall camp", venue: "Town Hall, Colombo 07", district: "Colombo",
    startsAt: "2026-12-22T08:30", endsAt: "2026-12-22T15:00", capacity: 42, status: "published" },
  { id: 102, name: "University camp", venue: "University of Colombo", district: "Colombo",
    startsAt: "2026-12-29T09:00", endsAt: "2026-12-29T14:00", capacity: 12, status: "published" },
  { id: 103, name: "Sports Complex camp", venue: "Gampaha Sports Complex", district: "Gampaha",
    startsAt: "2027-01-06T08:00", endsAt: "2027-01-06T13:00", capacity: 60, status: "published" },
];

let nextAppointmentId = 1;
const appointments = []; // { id, campId, scheduledAt, status: 'booked' | 'cancelled' }

export async function listPublishedCamps({ district = "", q = "" } = {}) {
  const needle = q.trim().toLowerCase();
  const rows = publishedCamps
    .filter((c) => !district || c.district === district)
    .filter((c) => !needle || c.venue.toLowerCase().includes(needle) || c.name.toLowerCase().includes(needle))
    .map((c) => ({
      ...c,
      registered: appointments.some((a) => a.campId === c.id && a.status === "booked"),
    }));
  return wait(rows);
}

/** Pre-register (FR-10). A donor cannot register twice for the same camp. */
export async function preRegister(campId, scheduledAt) {
  if (appointments.some((a) => a.campId === campId && a.status === "booked")) {
    throw new Error("You are already registered for this camp.");
  }
  const appointment = { id: nextAppointmentId++, campId, scheduledAt, status: "booked" };
  appointments.push(appointment);
  return wait({ ...appointment });
}

export async function cancelRegistration(campId) {
  const found = appointments.find((a) => a.campId === campId && a.status === "booked");
  if (!found) throw new Error("No booking to cancel.");
  found.status = "cancelled";
  return wait({ ...found });
}
// ---------- Donation history (FR-13 read side) ----------
// MOCK. Field names follow the donations table. Synthetic data only.
const DONATION_INTERVAL_DAYS = 120; // rule_sets.settings.donation_interval_days (synthetic)

const mockDonations = [
  { id: 1, collectedAt: "2026-08-02T09:30", bloodBank: "National Blood Centre", volumeMl: 450, precheckOutcome: "passed", status: "completed" },
  { id: 2, collectedAt: "2026-03-18T10:00", bloodBank: "Town Hall camp, Colombo 07", volumeMl: 450, precheckOutcome: "passed", status: "completed" },
  { id: 3, collectedAt: "2025-10-10T11:00", bloodBank: "University of Colombo camp", volumeMl: null, precheckOutcome: "deferred", status: "incomplete" },
  { id: 4, collectedAt: "2025-06-02T09:15", bloodBank: "National Blood Centre", volumeMl: 450, precheckOutcome: "passed", status: "completed" },
];

export async function getMyDonations() {
  const completed = mockDonations.filter((d) => d.status === "completed");
  const last = completed.length ? completed[0].collectedAt.slice(0, 10) : null;
  let nextEligible = null;
  if (last) {
    const next = new Date(last);
    next.setDate(next.getDate() + DONATION_INTERVAL_DAYS);
    nextEligible = next.toISOString().slice(0, 10);
  }
  return wait({
    donations: mockDonations.map((d) => ({ ...d })),
    summary: {
      total: completed.length,
      totalVolumeMl: completed.reduce((sum, d) => sum + (d.volumeMl || 0), 0),
      lastDonation: last,
      nextEligible,
    },
  });
}
// ---------- SMS preferences (FR-05, FR-37) ----------
// MOCK. Field names follow the donors table. Synthetic data only.
const mockPreferences = {
  phone: "077 ••• 4567",
  smsConsent: true,
  consentSource: "self_registration",
  consentAt: "2022-01-12T10:00",
  doNotContact: false,
  optedOutAt: null,
};

export async function getSmsPreferences() {
  return wait({ ...mockPreferences });
}

/** Turn SMS consent on or off. Keeps the schema rule: consent on => consent_at is set. */
export async function saveSmsPreferences(smsConsent) {
  const now = new Date().toISOString().slice(0, 16);
  if (smsConsent) {
    mockPreferences.smsConsent = true;
    mockPreferences.consentSource = "self_registration";
    mockPreferences.consentAt = now;
    mockPreferences.doNotContact = false;
    mockPreferences.optedOutAt = null;
  } else {
    mockPreferences.smsConsent = false;
    mockPreferences.doNotContact = true;
    mockPreferences.optedOutAt = now;
  }
  return wait({ ...mockPreferences });
}