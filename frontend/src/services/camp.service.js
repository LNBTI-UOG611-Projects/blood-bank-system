// Camp manager API calls (FR-08, FR-09).
// MOCK VERSION: data is kept in memory until Amanda's shared migration (blood_camps) is ready.
// When the real API exists, only this file changes (use api.js like admin.service.js).
// Synthetic data only. No money fields (AC-07).

let nextId = 1;
const camps = [];

const wait = (value) => new Promise((resolve) => setTimeout(() => resolve(value), 150));

/** Checks the same rules as the schema. Returns { field: "message" } (empty = OK). */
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

function toCamp(c) {
  return { ...c };
}

/** GET camps managed by me (newest first). */
export async function listMyCamps() {
  return wait([...camps].reverse().map(toCamp));
}

/** Create a camp as 'draft'. */
export async function createDraft(values, bloodBank) {
  const camp = {
    id: nextId++,
    bloodBankId: bloodBank?.id ?? null,
    bloodBankName: bloodBank?.name ?? "",
    name: values.name.trim(),
    venue: values.venue.trim(),
    district: values.district,
    startsAt: values.startsAt,
    endsAt: values.endsAt,
    expectedDonors: values.expectedDonors === "" ? null : Number(values.expectedDonors),
    organiserName: values.organiserName?.trim() || null,
    organiserPhone: values.organiserPhone?.trim() || null,
    status: "draft",
    rejectionReason: null,
  };
  camps.push(camp);
  return wait(toCamp(camp));
}

/** Move a draft to 'pending_approval' (FR-09). */
export async function submitForApproval(id) {
  const camp = camps.find((c) => c.id === id);
  if (!camp) throw new Error("Camp not found.");
  if (camp.status !== "draft") throw new Error("Only a draft camp can be submitted.");
  camp.status = "pending_approval";
  return wait(toCamp(camp));
}