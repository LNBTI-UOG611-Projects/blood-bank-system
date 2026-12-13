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