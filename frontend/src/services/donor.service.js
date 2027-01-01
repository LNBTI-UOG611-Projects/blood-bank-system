// Donor API calls. Profile and SMS preferences use the REAL API.
// Camps (pre-register) and donation history below are still MOCK. Synthetic data only.
import api from "./api";
import { apiError } from "./admin.service";

export { apiError };

// ---------- Donor profile (FR-05) ----------
function toProfile(p) {
  if (!p) return null;
  return {
    id: p.id, fullName: p.full_name, dateOfBirth: p.date_of_birth, sex: p.sex,
    bloodGroup: p.blood_group, phone: p.phone, district: p.district,
    smsConsent: p.sms_consent, consentAt: p.consent_at, status: p.status,
  };
}

/** GET /donor/profile: null until the donor completes the profile. */
export async function getProfile() {
  const { data } = await api.get("/donor/profile");
  return toProfile(data.profile);
}

/** POST /donor/profile ("Complete your donor profile") */
export async function completeProfile(v, smsConsent) {
  const { data } = await api.post("/donor/profile", {
    profile: {
      full_name: v.fullName.trim(), date_of_birth: v.dateOfBirth, sex: v.sex,
      blood_group: v.bloodGroup || null, phone: v.phone.trim(), district: v.district,
    },
    sms_consent: smsConsent,
  });
  return toProfile(data.profile);
}

/** PATCH /donor/profile */
export async function updateProfile(v) {
  const { data } = await api.patch("/donor/profile", {
    profile: {
      full_name: v.fullName.trim(), date_of_birth: v.dateOfBirth, sex: v.sex,
      blood_group: v.bloodGroup || null, phone: v.phone.trim(), district: v.district,
    },
  });
  return toProfile(data.profile);
}

// ---------- SMS preferences (FR-05, FR-37) ----------
function toPrefs(s) {
  return {
    phone: s.phone, smsConsent: s.sms_consent, consentSource: s.consent_source,
    consentAt: s.consent_at, doNotContact: s.do_not_contact, optedOutAt: s.opted_out_at,
  };
}

/** GET /donor/sms_preferences (422 "Complete your donor profile first" if no profile) */
export async function getSmsPreferences() {
  const { data } = await api.get("/donor/sms_preferences");
  return toPrefs(data.sms_preferences);
}

/** PATCH /donor/sms_preferences */
export async function saveSmsPreferences(smsConsent) {
  const { data } = await api.patch("/donor/sms_preferences", { sms_consent: smsConsent });
  return toPrefs(data.sms_preferences);
}

// ---------- Camps and pre-registration (FR-10): REAL API ----------
function toCamp(c) {
  return {
    id: c.id, name: c.name, venue: c.venue, district: c.district,
    startsAt: c.starts_at, endsAt: c.ends_at, capacity: c.capacity, bloodBankName: c.blood_bank_name,
  };
}

/** Published camps (public list) + which ones I am registered for. */
export async function listPublishedCamps({ district = "", q = "" } = {}) {
  const [campsRes, mineRes] = await Promise.all([
    api.get("/camps/published"),
    api.get("/donor/appointments"),
  ]);
  const booked = new Map(
    mineRes.data.appointments.filter((a) => a.status === "booked").map((a) => [a.camp_id, a.id])
  );
  const needle = q.trim().toLowerCase();
  return campsRes.data.camps
    .map(toCamp)
    .filter((c) => !district || c.district === district)
    .filter((c) => !needle || c.venue.toLowerCase().includes(needle) || c.name.toLowerCase().includes(needle))
    .map((c) => ({ ...c, registered: booked.has(c.id), appointmentId: booked.get(c.id) || null }));
}

/** POST /donor/appointments */
export async function preRegister(campId) {
  const { data } = await api.post("/donor/appointments", { camp_id: campId });
  return data.appointment;
}

/** POST /donor/appointments/:id/cancel */
export async function cancelRegistration(appointmentId) {
  const { data } = await api.post(`/donor/appointments/${appointmentId}/cancel`);
  return data.appointment;
}
// ---------- Donation history (FR-13 read side): REAL API ----------
/** GET /donor/donations (read-only) */
export async function getMyDonations() {
  const { data } = await api.get("/donor/donations");
  return {
    donations: data.donations.map((d) => ({
      id: d.id, collectedAt: d.collected_at, bloodBank: d.blood_bank, volumeMl: d.volume_ml,
      precheckOutcome: d.precheck_outcome, status: d.status,
    })),
    summary: {
      total: data.summary.total, totalVolumeMl: data.summary.total_volume_ml,
      lastDonation: data.summary.last_donation, nextEligible: data.summary.next_eligible,
    },
  };
}

// ---------- Camp notices I received (FR-38): REAL API ----------
function toMessage(m) {
  return {
    id: m.id, message: m.message, campName: m.camp_name, sentAt: m.sent_at,
    status: m.status, response: m.response,
  };
}

/** GET /donor/sms_messages (422 "Complete your donor profile first" if no profile) */
export async function listMessages() {
  const { data } = await api.get("/donor/sms_messages");
  return data.messages.map(toMessage);
}

/** POST /donor/sms_messages/:id/respond  (accepted | declined) */
export async function respondToMessage(id, response) {
  const { data } = await api.post(`/donor/sms_messages/${id}/respond`, { response });
  return toMessage(data.message);
}

// ---------- Dashboard numbers ----------
/** GET /donor/dashboard */
export async function getDonorDashboard() {
  const { data } = await api.get("/donor/dashboard");
  return {
    profileCompleted: data.profile_completed, bloodGroup: data.blood_group,
    totalDonations: data.total_donations, lastDonation: data.last_donation, nextEligible: data.next_eligible,
    nextCamp: data.next_camp && { name: data.next_camp.name, startsAt: data.next_camp.starts_at },
  };
}