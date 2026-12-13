// Camp manager API calls (FR-08, FR-09).
// Plan camp uses the REAL API. Registrations, Sponsors and Outcomes below are still MOCK.
// Synthetic data only. No money fields (AC-07).
import api from "./api";
import { apiError } from "./admin.service";

export { apiError };

// Used by the mock sections below
const wait = (value) => new Promise((resolve) => setTimeout(() => resolve(value), 150));

/** Quick checks before calling the server (the server checks again). { field: "message" } */
export function validateCamp(c) {
  const errors = {};
  if (!c.name?.trim()) errors.name = "Enter a camp name.";
  if (!c.venue?.trim()) errors.venue = "Enter the venue.";
  if (!c.district) errors.district = "Choose a district.";
  if (!c.startsAt) errors.startsAt = "Choose the start date and time.";
  if (!c.endsAt) errors.endsAt = "Choose the end date and time.";
  if (c.startsAt && c.endsAt && c.endsAt <= c.startsAt) {
    errors.endsAt = "The end time must be after the start time.";
  }
  if (c.expectedDonors !== "" && c.expectedDonors != null && Number(c.expectedDonors) < 0) {
    errors.expectedDonors = "Expected donors cannot be negative.";
  }
  return errors;
}

// The API uses snake_case; the React app uses camelCase.
function toCamp(c) {
  return {
    id: c.id,
    bloodBankId: c.blood_bank_id,
    bloodBankName: c.blood_bank_name,
    name: c.name,
    venue: c.venue,
    district: c.district,
    startsAt: c.starts_at,
    endsAt: c.ends_at,
    expectedDonors: c.expected_donors,
    capacity: c.capacity,
    organiserName: c.organiser_name,
    organiserPhone: c.organiser_phone,
    status: c.status,
    rejectionReason: c.rejection_reason,
    attendedCount: c.attended_count,
  };
}

/** GET /camp_manager/camps: this blood bank's camps, newest first. */
export async function listMyCamps() {
  const { data } = await api.get("/camp_manager/camps");
  return data.camps.map(toCamp);
}

/** POST /camp_manager/camps: always created as a draft. */
export async function createDraft(values) {
  const { data } = await api.post("/camp_manager/camps", {
    camp: {
      name: values.name.trim(),
      venue: values.venue.trim(),
      district: values.district,
      starts_at: values.startsAt,
      ends_at: values.endsAt,
      expected_donors: values.expectedDonors === "" ? null : Number(values.expectedDonors),
      organiser_name: values.organiserName?.trim() || null,
      organiser_phone: values.organiserPhone?.trim() || null,
    },
  });
  return toCamp(data.camp);
}

/** POST /camp_manager/camps/:id/submit: draft -> pending_approval (FR-09). */
export async function submitForApproval(id) {
  const { data } = await api.post(`/camp_manager/camps/${id}/submit`);
  return toCamp(data.camp);
}

// ---------- Registrations (FR-10) ----------
// MOCK: donors who pre-registered for a camp. Appointment status values follow the schema.
const mockRegistrations = [
  { id: 1, campId: 101, donorName: "Kasuni Silva", bloodGroup: "O+", phone: "077 ••• 4567", scheduledAt: "2026-12-22T09:00", status: "booked" },
  { id: 2, campId: 101, donorName: "Nimal Perera", bloodGroup: "A+", phone: "077 ••• 4521", scheduledAt: "2026-12-22T09:00", status: "booked" },
  { id: 3, campId: 101, donorName: "Ishara Bandara", bloodGroup: "B+", phone: "070 ••• 6604", scheduledAt: "2026-12-22T10:30", status: "booked" },
  { id: 4, campId: 101, donorName: "Chamara Wijesinghe", bloodGroup: "O-", phone: "071 ••• 3310", scheduledAt: "2026-12-22T12:00", status: "cancelled" },
  { id: 5, campId: 102, donorName: "Dilini Jayasinghe", bloodGroup: "AB+", phone: "076 ••• 1192", scheduledAt: "2026-12-29T09:00", status: "booked" },
];

export const REGISTRATION_CAMPS = [
  { id: 101, name: "Town Hall camp", startsAt: "2026-12-22T08:30", capacity: 42 },
  { id: 102, name: "University camp", startsAt: "2026-12-29T09:00", capacity: 12 },
];

/** Registered donors of one camp (read-only list). */
export async function listRegistrations(campId, q = "") {
  const needle = q.trim().toLowerCase();
  const rows = mockRegistrations
    .filter((r) => r.campId === Number(campId))
    .filter((r) => !needle || r.donorName.toLowerCase().includes(needle) || r.phone.includes(needle));
  return wait(rows.map((r) => ({ ...r })));
}
// ---------- Camp sponsorships (FR-11, FR-12) ----------
// MOCK. Field names follow camp_sponsorships. NO money fields (AC-07). Synthetic data only.
const mockSponsorships = [
  { id: 1, campName: "Town Hall camp", sponsorName: "Lanka Foods (Pvt) Ltd", supportType: "refreshments",
    description: "Free breakfast and drinks for donors and volunteers.", quantityDetail: "200 food packs",
    deliveryDate: "2026-12-22", status: "proposed", decidedAt: null },
  { id: 2, campName: "Town Hall camp", sponsorName: "City Print House", supportType: "publicity",
    description: "Posters and banners for the camp.", quantityDetail: "50 posters, 4 banners",
    deliveryDate: "2026-12-18", status: "proposed", decidedAt: null },
  { id: 3, campName: "University camp", sponsorName: "Gampaha Traders", supportType: "refreshments",
    description: "Drinks for donors.", quantityDetail: "150 bottles",
    deliveryDate: "2026-12-29", status: "accepted", decidedAt: "2026-12-10T09:00" },
];

export async function listSponsorships() {
  return wait(mockSponsorships.map((s) => ({ ...s })));
}

/** Accept or decline an offer (FR-12). Only a 'proposed' offer can be decided. */
export async function decideSponsorship(id, decision) {
  if (!["accepted", "declined"].includes(decision)) throw new Error("Invalid decision.");
  const offer = mockSponsorships.find((s) => s.id === id);
  if (!offer) throw new Error("Offer not found.");
  if (offer.status !== "proposed") throw new Error("This offer was already decided.");
  offer.status = decision;
  offer.decidedAt = new Date().toISOString().slice(0, 16);
  return wait({ ...offer });
}
// ---------- Camp outcomes (FR-09 outcome) ----------
// MOCK. blood_camps.attended_count + status 'completed'. Collected/deferred would come from donations.
const mockOutcomeCamps = [
  { id: 201, name: "Gampaha Sports Complex camp", startsAt: "2026-10-18T08:00", status: "published",
    attendedCount: null, collected: 190, deferred: 24 },
  { id: 202, name: "Moratuwa Town Hall camp", startsAt: "2026-09-20T08:30", status: "completed",
    attendedCount: 160, collected: 142, deferred: 18 },
];

export async function listOutcomeCamps() {
  return wait(mockOutcomeCamps.map((c) => ({ ...c })));
}

/** Save attended_count and complete a published camp. */
export async function saveOutcome(campId, attendedCount) {
  const camp = mockOutcomeCamps.find((c) => c.id === Number(campId));
  if (!camp) throw new Error("Camp not found.");
  if (camp.status !== "published") throw new Error("Only an approved (published) camp can be completed.");
  const n = Number(attendedCount);
  if (attendedCount === "" || !Number.isInteger(n) || n < 0) throw new Error("Attended count must be 0 or more.");
  camp.attendedCount = n;
  camp.status = "completed";
  return wait({ ...camp });
}