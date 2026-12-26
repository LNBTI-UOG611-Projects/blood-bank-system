import api from "./api";

// The API uses snake_case (full_name); the React app uses camelCase (fullName).
// Every Admin call is checked again by the server (only the admin role gets 200).

/** Drop empty filters so the URL stays clean: { q: "", role: "donor" } → { role: "donor" } */
function clean(params) {
  return Object.fromEntries(Object.entries(params).filter(([, v]) => v !== "" && v !== null && v !== undefined));
}

// ---------- Errors ----------
const FIELD_NAMES = { full_name: "fullName", institution: "institutionId", institution_id: "institutionId", bank_type: "bankType" };

/**
 * Turns a failed request into { message, fields } for a form.
 * 422 errors come as { errors: { email: ["has already been taken"] } } or { error: "..." }.
 */
export function apiError(error) {
  if (!error.response) {
    return { message: "Cannot reach the server. Check that the backend is running.", fields: {} };
  }
  const { data, status } = error.response;
  const fields = {};
  Object.entries(data?.errors || {}).forEach(([field, messages]) => {
    if (field !== "base") fields[FIELD_NAMES[field] || field] = messages[0];
  });
  const first = Object.values(fields)[0];
  const message =
    data?.error ||
    data?.errors?.base?.[0] ||
    first ||
    (status === 403 ? "You are not allowed to do this." : "Something went wrong. Please try again.");
  return { message, fields };
}

// ---------- Users (FR-02) ----------
function toUser(u) {
  return {
    id: u.id,
    email: u.email,
    fullName: u.full_name,
    role: u.role,
    institution: u.institution, // { id, name, kind } or null
    active: u.active,
    disabledAt: u.disabled_at,
    createdAt: u.created_at,
  };
}

/** GET /admin/users → { users, meta: { page, pages, total } } */
export async function listUsers({ q, role, status, institutionId, page, perPage } = {}) {
  const { data } = await api.get("/admin/users", {
    params: clean({ q, role, status, institution_id: institutionId, page, per_page: perPage }),
  });
  return { users: data.users.map(toUser), meta: data.meta };
}

/** POST /admin/users → { user, temporaryPassword } (the password is shown once) */
export async function createUser({ email, fullName, role, institutionId }) {
  const { data } = await api.post("/admin/users", {
    user: { email, full_name: fullName, role, institution_id: institutionId || null },
  });
  return { user: toUser(data.user), temporaryPassword: data.temporary_password };
}

/** PATCH /admin/users/:id */
export async function updateUser(id, { fullName, role, institutionId }) {
  const { data } = await api.patch(`/admin/users/${id}`, {
    user: { full_name: fullName, role, institution_id: institutionId || null },
  });
  return toUser(data.user);
}

export async function disableUser(id, reason) {
  const { data } = await api.post(`/admin/users/${id}/disable`, { reason });
  return toUser(data.user);
}

export async function enableUser(id) {
  const { data } = await api.post(`/admin/users/${id}/enable`);
  return toUser(data.user);
}

/** POST /admin/users/:id/reset_password → the NEW temporary password (shown once) */
export async function resetPassword(id) {
  const { data } = await api.post(`/admin/users/${id}/reset_password`);
  return { user: toUser(data.user), temporaryPassword: data.temporary_password };
}

// ---------- Institutions (FR-02) ----------
function toInstitution(i) {
  return {
    id: i.id,
    name: i.name,
    kind: i.kind, // "blood_bank" or "hospital"
    district: i.district,
    phone: i.phone,
    bankType: i.bank_type,
    active: i.active,
    activeStaff: i.active_staff,
    linked: i.linked, // only from getInstitution
    createdAt: i.created_at,
  };
}

/** GET /admin/institutions?kind=&status=&q= → [institution] (with activeStaff) */
export async function listInstitutions({ kind, status, q } = {}) {
  const { data } = await api.get("/admin/institutions", { params: clean({ kind, status, q }) });
  return data.institutions.map(toInstitution);
}

export async function createInstitution({ name, kind, district, phone, bankType }) {
  const { data } = await api.post("/admin/institutions", {
    institution: { name, kind, district: district || null, phone: phone || null, bank_type: bankType || null },
  });
  return toInstitution(data.institution);
}

/** PATCH — the kind (bank/hospital) can never be changed */
export async function updateInstitution(id, { name, district, phone, bankType }) {
  const { data } = await api.patch(`/admin/institutions/${id}`, {
    institution: { name, district: district || null, phone: phone || null, bank_type: bankType || null },
  });
  return toInstitution(data.institution);
}

export async function deactivateInstitution(id, reason) {
  const { data } = await api.post(`/admin/institutions/${id}/deactivate`, { reason });
  return toInstitution(data.institution);
}

export async function activateInstitution(id) {
  const { data } = await api.post(`/admin/institutions/${id}/activate`);
  return toInstitution(data.institution);
}

// ---------- Hospital ↔ blood bank links (FR-25) ----------
function toLink(l) {
  return { id: l.id, active: l.active, hospital: l.hospital, bloodBank: l.blood_bank, createdAt: l.created_at };
}

export async function listLinks({ hospitalId, bloodBankId, status } = {}) {
  const { data } = await api.get("/admin/hospital_bank_links", {
    params: clean({ hospital_id: hospitalId, blood_bank_id: bloodBankId, status }),
  });
  return data.links.map(toLink);
}

export async function createLink(hospitalId, bloodBankId) {
  const { data } = await api.post("/admin/hospital_bank_links", { hospital_id: hospitalId, blood_bank_id: bloodBankId });
  return toLink(data.link);
}

export async function removeLink(id, reason) {
  const { data } = await api.post(`/admin/hospital_bank_links/${id}/deactivate`, { reason });
  return toLink(data.link);
}

// ---------- Audit log (FR-43, read-only) ----------
function toEvent(e) {
  return {
    id: e.id,
    createdAt: e.created_at,
    action: e.action,
    outcome: e.outcome,
    actor: e.actor, // { id, email, role } or null
    entity: e.entity, // { type, id } or null
    reason: e.reason,
    details: e.details || {},
    ipAddress: e.ip_address,
  };
}

/** GET /admin/audit_events → { events, meta } (opening it is itself recorded) */
export async function listAuditEvents({ actionPrefix, outcome, from, to, page, perPage } = {}) {
  const { data } = await api.get("/admin/audit_events", {
    params: clean({ action_prefix: actionPrefix, outcome, from, to, page, per_page: perPage }),
  });
  return { events: data.audit_events.map(toEvent), meta: data.meta };
}

// ---------- Admin dashboard numbers ----------
/** GET /admin/stats → { users: { total, disabled, byRole }, institutions: {…}, audit: {…} } */
export async function getAdminStats() {
  const { data } = await api.get("/admin/stats");
  return {
    users: { total: data.users.total, active: data.users.active, disabled: data.users.disabled, byRole: data.users.by_role },
    institutions: {
      bloodBanks: data.institutions.blood_banks,
      hospitals: data.institutions.hospitals,
      inactive: data.institutions.inactive,
      links: data.institutions.links,
    },
    audit: { today: data.audit.today, deniedLast7Days: data.audit.denied_last_7_days },
  };
}

// ---------- Rule settings (FR-45) ----------
// settings keep the database keys and values exactly (expiry_days.red_cells, low_stock["O-"] …)
function toRuleSet(r) {
  return {
    id: r.id,
    version: r.version,
    label: r.label,
    status: r.status,
    settings: r.settings,
    createdByName: r.created_by_name,
    activatedByName: r.activated_by_name,
    activatedAt: r.activated_at,
    createdAt: r.created_at,
    updatedAt: r.updated_at,
  };
}

/** GET /admin/rule_sets → { ruleSets, defaults, limits, usage } (usage: units per rule set id) */
export async function listRuleSets() {
  const { data } = await api.get("/admin/rule_sets");
  return { ruleSets: data.rule_sets.map(toRuleSet), defaults: data.defaults, limits: data.limits, usage: data.usage };
}

/** POST /admin/rule_sets → a new DRAFT copied from fromId (default: the active version) */
export async function createRuleSet({ label, fromId }) {
  const { data } = await api.post("/admin/rule_sets", { rule_set: { label, from_id: fromId } });
  return toRuleSet(data.rule_set);
}

/** PATCH /admin/rule_sets/:id (drafts only) */
export async function updateRuleSet(id, { label, settings }) {
  const { data } = await api.patch(`/admin/rule_sets/${id}`, { rule_set: { label, settings } });
  return toRuleSet(data.rule_set);
}

/** POST /admin/rule_sets/:id/activate — the old active version becomes retired */
export async function activateRuleSet(id, reason) {
  const { data } = await api.post(`/admin/rule_sets/${id}/activate`, { reason });
  return toRuleSet(data.rule_set);
}

/** DELETE /admin/rule_sets/:id (drafts only) */
export async function deleteRuleSet(id) {
  await api.delete(`/admin/rule_sets/${id}`);
}
