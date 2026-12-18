import api from "./api";
import mockApi from "./mocks/medicalOfficer.mock";

// Medical Officer In-Charge API (own blood bank only; the server takes the bank from the login).
// The API sends database column names (snake_case); this file turns them into camelCase for React.
// Values (statuses, blood groups) stay EXACTLY as in the database: see utils/schema.js.
//
// PREVIEW SWITCH (UI built before the backend): put VITE_MO_MOCK=1 in frontend/.env.local and restart
// npm run dev. Every call below is then answered by services/mocks/medicalOfficer.mock.js, which returns
// the SAME JSON the Rails API will return. When the backend is ready: remove the switch, delete the mock
// file and the two mock lines here. Nothing else changes.
export const PREVIEW_MODE = import.meta.env.VITE_MO_MOCK === "1";

function clean(params = {}) {
  return Object.fromEntries(Object.entries(params).filter(([, v]) => v !== "" && v !== null && v !== undefined && v !== false));
}

async function request(method, url, { params, data } = {}) {
  if (PREVIEW_MODE) return mockApi(method, url, { params: clean(params), data });
  const res = await api.request({ method, url, params: clean(params), data });
  return res.data;
}

// ---------------------------------------------------------------- dashboard
/** GET /medical_officer/dashboard */
export async function getOfficerDashboard() {
  const d = await request("get", "/medical_officer/dashboard");
  return {
    bank: d.bank,
    generatedAt: d.generated_at,
    demoData: d.demo_data,
    ruleSet: d.rule_set && { version: d.rule_set.version, donationIntervalDays: d.rule_set.donation_interval_days },
    camps: { pending: d.camps.pending, nextPending: d.camps.next_pending.map(toCamp) },
    donors: { active: d.donors.active, contactable: d.donors.contactable, contactableByGroup: d.donors.contactable_by_group },
    campaigns: { active: d.campaigns.active, sentThisMonth: d.campaigns.sent_this_month },
    responses7Days: d.responses_7_days, // { accepted, declined, no_reply }
    lowStock: d.low_stock, // [{ blood_group, available, threshold }] or null (no active rule set)
  };
}

// ---------------------------------------------------------------- camps (FR-09)
function toCamp(c) {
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
    createdAt: c.created_at,
  };
}

/** GET /medical_officer/camps?status=pending_approval|published|draft */
export async function listCamps({ status = "pending_approval", page } = {}) {
  const d = await request("get", "/medical_officer/camps", { params: { status, page } });
  return { camps: d.camps.map(toCamp), meta: d.meta };
}

/** POST /medical_officer/camps/:id/approve → published */
export async function approveCamp(id) {
  const d = await request("post", `/medical_officer/camps/${id}/approve`);
  return toCamp(d.camp);
}

/** POST /medical_officer/camps/:id/reject { reason } → back to draft */
export async function rejectCamp(id, reason) {
  const d = await request("post", `/medical_officer/camps/${id}/reject`, { data: { reason } });
  return toCamp(d.camp);
}

// ---------------------------------------------------------------- donor records (FR-07, FR-23)
function toDonor(x) {
  return {
    id: x.id,
    fullName: x.full_name,
    dateOfBirth: x.date_of_birth,
    sex: x.sex,
    bloodGroup: x.blood_group,
    phone: x.phone,
    district: x.district,
    smsConsent: x.sms_consent,
    consentAt: x.consent_at,
    doNotContact: x.do_not_contact,
    callupSuppressed: x.callup_suppressed,
    status: x.status,
    lastDonationAt: x.last_donation_at,
    donationCount: x.donation_count,
    activeDeferral: x.active_deferral && {
      categoryCode: x.active_deferral.category_code,
      startDate: x.active_deferral.start_date,
      endDate: x.active_deferral.end_date,
    },
    createdAt: x.created_at,
  };
}

/** GET /medical_officer/donors?q=&blood_group=&district=&contact=contactable|no_consent|do_not_contact|suppressed|deferred&page= */
export async function listDonors({ q, bloodGroup, district, contact, page } = {}) {
  const d = await request("get", "/medical_officer/donors", {
    params: { q, blood_group: bloodGroup, district, contact, page },
  });
  return { donors: d.donors.map(toDonor), meta: d.meta };
}

/** PATCH /medical_officer/donors/:id — permitted master/contact fields only (audited) */
export async function updateDonor(id, { fullName, phone, district, bloodGroup, status, doNotContact, callupSuppressed }) {
  const d = await request("patch", `/medical_officer/donors/${id}`, {
    data: {
      donor: {
        full_name: fullName, phone, district, blood_group: bloodGroup, status,
        do_not_contact: doNotContact, callup_suppressed: callupSuppressed,
      },
    },
  });
  return toDonor(d.donor);
}

const toDeferral = (x) => ({
  id: x.id, categoryCode: x.category_code, startDate: x.start_date, endDate: x.end_date,
  active: x.active, recordedByName: x.recorded_by_name,
});

/** GET /medical_officer/donors/:id/deferrals (Should, FR-23) */
export async function listDeferrals(donorId) {
  const d = await request("get", `/medical_officer/donors/${donorId}/deferrals`);
  return d.deferrals.map(toDeferral);
}

/** POST /medical_officer/donors/:id/deferrals { category_code, start_date, end_date } */
export async function addDeferral(donorId, { categoryCode, startDate, endDate }) {
  const d = await request("post", `/medical_officer/donors/${donorId}/deferrals`, {
    data: { deferral: { category_code: categoryCode, start_date: startDate, end_date: endDate || null } },
  });
  return toDeferral(d.deferral);
}

// ---------------------------------------------------------------- candidates (FR-36, FR-37)
/**
 * GET /medical_officer/candidates?blood_group=O-&district=Colombo
 * A list of donors to REVIEW — never a final eligibility decision (PRD FR-36, AC-18).
 * ruleSet null = no active rule set → no list (fail closed).
 */
export async function findCandidates({ bloodGroup, district }) {
  const d = await request("get", "/medical_officer/candidates", { params: { blood_group: bloodGroup, district } });
  return {
    ruleSet: d.rule_set && { version: d.rule_set.version, donationIntervalDays: d.rule_set.donation_interval_days },
    totalChecked: d.total_checked,
    excluded: d.excluded, // { inactive, no_consent, do_not_contact, callup_suppressed, deferred, too_recent }
    candidates: d.candidates.map((c) => ({
      id: c.id, fullName: c.full_name, bloodGroup: c.blood_group, district: c.district,
      phoneMasked: c.phone_masked, lastDonationAt: c.last_donation_at, daysSinceDonation: c.days_since_donation,
    })),
  };
}

// ---------------------------------------------------------------- call-up campaigns (FR-37 – FR-39)
function toCampaign(c) {
  return {
    id: c.id,
    campaignType: c.campaign_type,
    bloodGroup: c.blood_group,
    district: c.district,
    ruleSetVersion: c.rule_set_version,
    messageTemplate: c.message_template,
    targetCount: c.target_count,
    status: c.status,
    createdByName: c.created_by_name,
    approvedByName: c.approved_by_name,
    approvedAt: c.approved_at,
    createdAt: c.created_at,
    counts: c.counts, // { queued, delivered, failed, suppressed, replied, accepted, declined }
    recipients: c.recipients?.map((r) => ({
      id: r.id, donorId: r.donor_id, fullName: r.full_name, bloodGroup: r.blood_group, phoneMasked: r.phone_masked,
      status: r.status, attempts: r.attempts, lastAttemptAt: r.last_attempt_at, response: r.response, respondedAt: r.responded_at,
    })),
  };
}

/** GET /medical_officer/sms_campaigns?status= */
export async function listCampaigns({ status, page } = {}) {
  const d = await request("get", "/medical_officer/sms_campaigns", { params: { status, page } });
  return { campaigns: d.sms_campaigns.map(toCampaign), meta: d.meta };
}

/** GET /medical_officer/sms_campaigns/:id (with recipients) */
export async function getCampaign(id) {
  const d = await request("get", `/medical_officer/sms_campaigns/${id}`);
  return toCampaign(d.sms_campaign);
}

/** POST /medical_officer/sms_campaigns — a DRAFT call-up for the reviewed donors */
export async function createCampaign({ bloodGroup, district, donorIds, messageTemplate }) {
  const d = await request("post", "/medical_officer/sms_campaigns", {
    data: { sms_campaign: { campaign_type: "call_up", blood_group: bloodGroup, district, donor_ids: donorIds, message_template: messageTemplate } },
  });
  return toCampaign(d.sms_campaign);
}

/** PATCH /medical_officer/sms_campaigns/:id { message_template } (draft only) */
export async function updateCampaign(id, { messageTemplate }) {
  const d = await request("patch", `/medical_officer/sms_campaigns/${id}`, { data: { sms_campaign: { message_template: messageTemplate } } });
  return toCampaign(d.sms_campaign);
}

/** DELETE /medical_officer/sms_campaigns/:id/recipients/:recipientId (draft only — human review, FR-37) */
export async function removeRecipient(id, recipientId) {
  const d = await request("delete", `/medical_officer/sms_campaigns/${id}/recipients/${recipientId}`);
  return toCampaign(d.sms_campaign);
}

/** POST /medical_officer/sms_campaigns/:id/{approve|send|retry_failed|cancel} */
async function campaignAction(id, action, data) {
  const d = await request("post", `/medical_officer/sms_campaigns/${id}/${action}`, { data });
  return toCampaign(d.sms_campaign);
}
export const approveCampaign = (id) => campaignAction(id, "approve");
export const sendCampaign = (id) => campaignAction(id, "send");
export const retryFailed = (id) => campaignAction(id, "retry_failed");
export const cancelCampaign = (id, reason) => campaignAction(id, "cancel", { reason });
