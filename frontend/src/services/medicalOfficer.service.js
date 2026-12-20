import api from "./api";

// Medical Officer In-Charge API (own blood bank only — the server takes the bank from the login).
// The API sends database column names (snake_case); this file turns them into camelCase for React.
// Status values stay EXACTLY as in the database: see utils/schema.js (CAMP_STATUSES).

function clean(params) {
  return Object.fromEntries(Object.entries(params).filter(([, v]) => v !== "" && v !== null && v !== undefined));
}

export function toCamp(c) {
  return {
    id: c.id,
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
    managerName: c.manager_name,
    approvedByName: c.approved_by_name,
    approvedAt: c.approved_at,
    bloodBankName: c.blood_bank_name,
    sponsors: c.sponsors || [], // organisation names only
  };
}

/** GET /medical_officer/dashboard — every home-page number in one request */
export async function getOfficerDashboard() {
  const { data } = await api.get("/medical_officer/dashboard");
  return {
    bank: data.bank,
    generatedAt: data.generated_at,
    demoData: data.demo_data,
    ruleSet: data.rule_set && { version: data.rule_set.version, donationIntervalDays: data.rule_set.donation_interval_days },
    camps: {
      pending: data.camps.pending,
      upcomingPublished: data.camps.upcoming_published,
      returned: data.camps.returned,
      nextPending: data.camps.next_pending.map(toCamp),
      nextPublished: data.camps.next_published.map(toCamp),
    },
    donors: {
      active: data.donors.active,
      contactable: data.donors.contactable,
      contactableByGroup: data.donors.contactable_by_group, // keys are database blood groups ("O-")
    },
    lowStock: data.low_stock, // [{ blood_group, available, threshold }] worst first, or null (no active rule set)
    callupsThisMonth: data.callups_this_month, // { campaigns, replied }
  };
}

/** GET /medical_officer/camps → { camps, counts, meta }. view: pending (default) | published | returned | all */
export async function listOfficerCamps({ view, page } = {}) {
  const { data } = await api.get("/medical_officer/camps", { params: clean({ view, page }) });
  return { camps: data.camps.map(toCamp), counts: data.counts, meta: data.meta };
}

/** POST /medical_officer/camps/:id/approve → published (FR-09). note = optional comment to the camp manager */
export async function approveCamp(id, note) {
  const { data } = await api.post(`/medical_officer/camps/${id}/approve`, { note });
  return toCamp(data.camp);
}

/** POST /medical_officer/camps/:id/reject → back to draft with the reason (FR-09) */
export async function rejectCamp(id, reason) {
  const { data } = await api.post(`/medical_officer/camps/${id}/reject`, { reason });
  return toCamp(data.camp);
}

// ---------- Donor records (FR-07 officer part, FR-23 read-only deferrals, FR-37 contact flags) ----------
function toDonorRow(d) {
  return {
    id: d.id,
    donorCode: d.donor_code, // "DN-00218"
    fullName: d.full_name,
    bloodGroup: d.blood_group,
    district: d.district,
    lastDonationAt: d.last_donation_at,
    status: d.status, // active | deferred | inactive (utils/schema.js DONOR_STATUSES)
    smsConsent: d.sms_consent,
    doNotContact: d.do_not_contact,
    callupSuppressed: d.callup_suppressed,
  };
}

function toDonor(d) {
  return {
    ...toDonorRow(d),
    dateOfBirth: d.date_of_birth,
    sex: d.sex,
    phone: d.phone,
    consentSource: d.consent_source,
    consentAt: d.consent_at,
    optedOutAt: d.opted_out_at,
    accountLinked: Boolean(d.user_id),
    donationsCount: d.donations_count,
    nextEligibleOn: d.next_eligible_on, // planning date from the synthetic rule set, null without one
    donationIntervalDays: d.donation_interval_days,
    deferrals: d.deferrals.map((f) => ({
      id: f.id, categoryCode: f.category_code, startDate: f.start_date, endDate: f.end_date,
      active: f.active, recordedByName: f.recorded_by_name,
    })),
    history: d.history.map((h) => ({
      id: h.id, collectedAt: h.collected_at, bloodBankName: h.blood_bank_name, campName: h.camp_name,
      volumeMl: h.volume_ml, status: h.status, precheckOutcome: h.precheck_outcome,
    })),
  };
}

/** GET /medical_officer/donors → { donors, meta (incl. registered), districts } */
export async function listOfficerDonors({ q, bloodGroup, district, status, page } = {}) {
  const { data } = await api.get("/medical_officer/donors", {
    params: clean({ q, blood_group: bloodGroup, district, status, page }),
  });
  return { donors: data.donors.map(toDonorRow), meta: data.meta, districts: data.districts };
}

/** GET /medical_officer/donors/:id → full record with deferrals and donation history */
export async function getOfficerDonor(id) {
  const { data } = await api.get(`/medical_officer/donors/${id}`);
  return toDonor(data.donor);
}

/**
 * PATCH /medical_officer/donors/:id. Editable: fullName, phone, district, status, doNotContact, callupSuppressed.
 * reason is needed when status or a contact flag changes (it goes to the audit log).
 */
export async function updateOfficerDonor(id, changes, reason) {
  const map = { fullName: "full_name", phone: "phone", district: "district", status: "status",
                doNotContact: "do_not_contact", callupSuppressed: "callup_suppressed" };
  const donor = Object.fromEntries(Object.entries(changes).filter(([k]) => map[k]).map(([k, v]) => [map[k], v]));
  const { data } = await api.patch(`/medical_officer/donors/${id}`, { donor, reason });
  return toDonor(data.donor);
}

// ---------- Find eligible donors = call-up candidates to REVIEW (FR-36, FR-37, AC-18) ----------
/**
 * GET /medical_officer/candidates → { candidates, meta, cutoff, ruleSet, excluded, districts }
 * lastBefore (YYYY-MM-DD) can only make the rule stricter. No active rule set → 422 (fail closed).
 */
export async function listCandidates({ bloodGroup, district, lastBefore, page } = {}) {
  const { data } = await api.get("/medical_officer/candidates", {
    params: clean({ blood_group: bloodGroup, district, last_before: lastBefore, page }),
  });
  return {
    candidates: data.candidates.map((c) => ({
      id: c.id, donorCode: c.donor_code, fullName: c.full_name, bloodGroup: c.blood_group, district: c.district,
      lastDonationAt: c.last_donation_at, donationsCount: c.donations_count,
    })),
    meta: data.meta,
    cutoff: data.cutoff, // last donation must be before this date
    ruleSet: { id: data.rule_set.id, version: data.rule_set.version, donationIntervalDays: data.rule_set.donation_interval_days },
    excluded: data.excluded, // { donated_recently: 4, no_consent: 2, ... } (utils/schema.js CANDIDATE_EXCLUSIONS)
    districts: data.districts,
  };
}
