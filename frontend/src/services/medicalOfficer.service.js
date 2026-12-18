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
