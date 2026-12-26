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
export async function listOfficerCamps({ view, page, perPage } = {}) {
  const { data } = await api.get("/medical_officer/camps", { params: clean({ view, page, per_page: perPage }) });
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
export async function listOfficerDonors({ q, bloodGroup, district, status, page, perPage } = {}) {
  const { data } = await api.get("/medical_officer/donors", {
    params: clean({ q, blood_group: bloodGroup, district, status, page, per_page: perPage }),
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
export async function listCandidates({ bloodGroup, district, lastBefore, page, perPage } = {}) {
  const { data } = await api.get("/medical_officer/candidates", {
    params: clean({ blood_group: bloodGroup, district, last_before: lastBefore, page, per_page: perPage }),
  });
  return {
    candidates: data.candidates.map((c) => ({
      id: c.id, donorCode: c.donor_code, fullName: c.full_name, bloodGroup: c.blood_group, district: c.district,
      phoneMasked: c.phone_masked, lastDonationAt: c.last_donation_at, donationsCount: c.donations_count,
    })),
    meta: data.meta,
    cutoff: data.cutoff, // last donation must be before this date
    ruleSet: { id: data.rule_set.id, version: data.rule_set.version, donationIntervalDays: data.rule_set.donation_interval_days },
    excluded: data.excluded, // { donated_recently: 4, no_consent: 2, ... } (utils/schema.js CANDIDATE_EXCLUSIONS)
    districts: data.districts,
  };
}

// ---------- Call-up campaigns: SIMULATED SMS only (FR-37, FR-38, FR-39) ----------
function toCampaign(c) {
  return {
    id: c.id,
    label: c.label, // "O− call-up · Dec 2026" (made by the server; the table has no name column)
    bloodGroup: c.blood_group,
    district: c.district,
    status: c.status, // utils/schema.js CAMPAIGN_STATUSES
    message: c.message,
    targetCount: c.target_count,
    counts: c.counts, // { queued, delivered, failed, suppressed, replied, accepted, declined }
    ruleSetVersion: c.rule_set_version,
    gateway: c.gateway, // always "Simulated"
    createdByName: c.created_by_name,
    createdAt: c.created_at,
    approvedByName: c.approved_by_name,
    approvedAt: c.approved_at,
  };
}

function toRecipient(l) {
  return {
    id: l.id, donorId: l.donor_id, donorCode: l.donor_code, fullName: l.full_name, phoneMasked: l.phone_masked,
    status: l.status, attempts: l.attempts, lastAttemptAt: l.last_attempt_at, response: l.response, respondedAt: l.responded_at,
  };
}

/** GET /medical_officer/campaigns → { campaigns, meta } newest first */
export async function listCampaigns({ page, perPage } = {}) {
  const { data } = await api.get("/medical_officer/campaigns", { params: clean({ page, per_page: perPage }) });
  return { campaigns: data.campaigns.map(toCampaign), meta: data.meta };
}

/** GET /medical_officer/campaigns/:id → { campaign, recipients, meta }. status filters recipients (e.g. "failed"). */
export async function getCampaign(id, { status, page } = {}) {
  const { data } = await api.get(`/medical_officer/campaigns/${id}`, { params: clean({ status, page }) });
  return { campaign: toCampaign(data.campaign), recipients: data.recipients.map(toRecipient), meta: data.meta };
}

/**
 * POST /medical_officer/campaigns → { campaign, skipped }. Makes a DRAFT; the server rechecks every donor.
 * skipped = selected donors who are no longer candidates (not queued).
 */
export async function createCampaign({ bloodGroup, district, lastBefore, donorIds, message }) {
  const { data } = await api.post("/medical_officer/campaigns",
    clean({ blood_group: bloodGroup, district, last_before: lastBefore, donor_ids: donorIds, message }));
  return { campaign: toCampaign(data.campaign), skipped: data.skipped };
}

/** POST /medical_officer/campaigns/:id/deliver → { result: { delivered, failed, suppressed }, campaign } */
export async function deliverCampaign(id) {
  const { data } = await api.post(`/medical_officer/campaigns/${id}/deliver`);
  return { result: data.result, campaign: toCampaign(data.campaign) };
}

/** POST /medical_officer/campaigns/:id/retry_failed → failed messages only, consent rechecked */
export async function retryFailedMessages(id) {
  const { data } = await api.post(`/medical_officer/campaigns/${id}/retry_failed`);
  return { result: data.result, campaign: toCampaign(data.campaign) };
}

/** POST /medical_officer/campaigns/:id/cancel — drafts only, reason saved in the audit log */
export async function cancelCampaign(id, reason) {
  const { data } = await api.post(`/medical_officer/campaigns/${id}/cancel`, { reason });
  return toCampaign(data.campaign);
}

/** POST /medical_officer/campaigns/:id/reply — response: "accepted" | "declined" (utils/schema.js SMS_RESPONSES) */
export async function recordReply(campaignId, logId, response) {
  const { data } = await api.post(`/medical_officer/campaigns/${campaignId}/reply`, { log_id: logId, response });
  return toRecipient(data.recipient);
}
