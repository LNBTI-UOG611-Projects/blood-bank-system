// Camp manager API calls (FR-08..FR-12, FR-36..FR-39). All sections use the REAL API.
// Synthetic data only. No money fields (AC-07).
import api from "./api";
import { apiError } from "./admin.service";

export { apiError };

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
/** GET /camp_manager/registrations?camp_id= */
export async function listRegistrations(campId) {
  const { data } = await api.get("/camp_manager/registrations", { params: { camp_id: campId } });
  return {
    camp: data.camp,
    rows: data.registrations.map((r) => ({
      id: r.id,
      scheduledAt: r.scheduled_at,
      status: r.status,
      donorName: r.donor_name,
      bloodGroup: r.blood_group,
      phone: r.phone,
    })),
  };
}

// ---------- Camp sponsorships (FR-12). NO money fields (AC-07). ----------
function toSponsorship(s) {
  return {
    id: s.id, campId: s.camp_id, campName: s.camp_name, sponsorName: s.sponsor_name,
    supportType: s.support_type, description: s.description, quantityDetail: s.quantity_detail,
    deliveryDate: s.delivery_date, status: s.status, decidedAt: s.decided_at,
  };
}

/** GET /camp_manager/sponsorships */
export async function listSponsorships() {
  const { data } = await api.get("/camp_manager/sponsorships");
  return data.sponsorships.map(toSponsorship);
}

/** POST /camp_manager/sponsorships/:id/decide (accepted | declined) */
export async function decideSponsorship(id, decision) {
  const { data } = await api.post(`/camp_manager/sponsorships/${id}/decide`, { decision });
  return toSponsorship(data.sponsorship);
}

// ---------- Camp outcomes (FR-09) ----------
function toOutcome(c) {
  return { ...toCamp(c), collected: c.collected, deferred: c.deferred };
}

/** GET /camp_manager/outcomes: published and completed camps of this blood bank. */
export async function listOutcomeCamps() {
  const { data } = await api.get("/camp_manager/outcomes");
  return data.camps.map(toOutcome);
}

/** PATCH /camp_manager/outcomes/:id: save attended_count and complete the camp. */
export async function saveOutcome(campId, attendedCount) {
  const { data } = await api.patch(`/camp_manager/outcomes/${campId}`, {
    attended_count: attendedCount === "" ? null : Number(attendedCount),
  });
  return toOutcome(data.camp);
}

// ---------- Camp SMS notices (FR-36..FR-39) ----------
function toNotice(n) {
  return {
    id: n.id, campId: n.camp_id, campName: n.camp_name, district: n.district, message: n.message_template,
    status: n.status, createdAt: n.created_at,
    recipients: n.recipients, delivered: n.delivered, suppressed: n.suppressed, replied: n.replied,
  };
}

/** GET /camp_manager/sms_notices */
export async function listNotices() {
  const { data } = await api.get("/camp_manager/sms_notices");
  return data.notices.map(toNotice);
}

/** POST /camp_manager/sms_notices (simulated gateway) */
export async function sendNotice(campId, message) {
  const { data } = await api.post("/camp_manager/sms_notices", { camp_id: campId, message });
  return toNotice(data.notice);
}

// ---------- Dashboard numbers ----------
/** GET /camp_manager/dashboard */
export async function getCampManagerDashboard() {
  const { data } = await api.get("/camp_manager/dashboard");
  return {
    upcoming: data.upcoming, pendingApproval: data.pending_approval, drafts: data.drafts,
    completed: data.completed, registeredDonors: data.registered_donors,
    nextCamp: data.next_camp && { id: data.next_camp.id, name: data.next_camp.name, startsAt: data.next_camp.starts_at },
  };
}