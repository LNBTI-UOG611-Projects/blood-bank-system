import api from "./api";

// Blood Bank Manager API (own bank only — the server takes the bank from the login, never from here).
// The API sends database column names (snake_case); this file turns them into camelCase for React.
// Values (statuses, blood groups, components) stay EXACTLY as in the database: see utils/schema.js.

function clean(params) {
  return Object.fromEntries(Object.entries(params).filter(([, v]) => v !== "" && v !== null && v !== undefined));
}

const toUnitSummary = (u) => ({
  id: u.id, unitCode: u.unit_code, bloodGroup: u.blood_group, componentType: u.component_type, expiresAt: u.expires_at,
});

/** GET /bank_manager/dashboard — every home-page number in one request */
export async function getManagerDashboard() {
  const { data } = await api.get("/bank_manager/dashboard");
  return {
    bank: data.bank,
    generatedAt: data.generated_at,
    demoData: data.demo_data,
    ruleSet: data.rule_set, // { id, version, label } or null (= warnings are off)
    stock: {
      counts: data.stock.counts, // { "O-": { red_cells: 3, ... } } — keys are database values
      byGroup: data.stock.by_group,
      totalAvailable: data.stock.total_available,
    },
    unitsByStatus: data.units_by_status,
    warnings: {
      lowStock: data.warnings.low_stock, // [{ blood_group, available, threshold }] or null
      expiryWarningDays: data.warnings.expiry_warning_days,
      expiringCount: data.warnings.expiring_count,
      expiringUnits: data.warnings.expiring_units.map(toUnitSummary),
    },
    requests: {
      inQueue: data.requests.in_queue,
      high: data.requests.high,
      standard: data.requests.standard,
      cancellationRequested: data.requests.cancellation_requested,
      oldestWaitingMinutes: data.requests.oldest_waiting_minutes,
    },
    reservations: { active: data.reservations.active, endingSoon: data.reservations.ending_within_10_minutes },
    donationsLast7Days: data.donations_last_7_days,
  };
}

/** GET /bank_manager/blood_units → { units, meta } */
export async function listBloodUnits({ bloodGroup, componentType, status, expiring, q, page, perPage } = {}) {
  const { data } = await api.get("/bank_manager/blood_units", {
    params: clean({ blood_group: bloodGroup, component_type: componentType, status, expiring: expiring ? "1" : "", q, page, per_page: perPage }),
  });
  return {
    units: data.blood_units.map((u) => ({
      ...toUnitSummary(u),
      volumeMl: u.volume_ml,
      collectedAt: u.collected_at,
      storageLocation: u.storage_location,
      screeningStatus: u.screening_status,
      status: u.status,
      ruleSetId: u.rule_set_id,
      available: u.available,
    })),
    meta: data.meta,
  };
}

function toRequest(r) {
  return {
    id: r.id,
    hospitalName: r.hospital_name,
    bloodGroup: r.blood_group,
    componentType: r.component_type,
    quantityRequested: r.quantity_requested,
    quantityReserved: r.quantity_reserved,
    quantityIssued: r.quantity_issued,
    quantityRemaining: r.quantity_remaining,
    urgency: r.urgency,
    status: r.status,
    ward: r.ward,
    referenceCode: r.reference_code,
    note: r.note,
    neededBy: r.needed_by,
    tierEnteredAt: r.tier_entered_at,
    createdAt: r.created_at,
    waitingMinutes: r.waiting_minutes,
    queuePosition: r.queue_position,
  };
}

/** GET /bank_manager/blood_requests → { requests, meta }. view: "queue" (default) or "all" */
export async function listBloodRequests({ view, urgency, status, page } = {}) {
  const { data } = await api.get("/bank_manager/blood_requests", { params: clean({ view, urgency, status, page }) });
  return { requests: data.blood_requests.map(toRequest), meta: data.meta };
}

/** POST /bank_manager/blood_requests/:id/change_priority (FR-29: reason required, audited) */
export async function changePriority(id, { urgency, reason }) {
  const { data } = await api.post(`/bank_manager/blood_requests/${id}/change_priority`, { urgency, reason });
  return toRequest(data.blood_request);
}

function toReservation(r) {
  return {
    id: r.id,
    status: r.status,
    reservedAt: r.reserved_at,
    expiresAt: r.expires_at,
    minutesLeft: r.minutes_left,
    releaseReason: r.release_reason,
    releasedAt: r.released_at,
    reservedByName: r.reserved_by_name,
    unit: { ...toUnitSummary(r.blood_unit), status: r.blood_unit.status },
    request: {
      id: r.blood_request.id,
      referenceCode: r.blood_request.reference_code,
      urgency: r.blood_request.urgency,
      status: r.blood_request.status,
      hospitalName: r.blood_request.hospital_name,
      quantityRequested: r.blood_request.quantity_requested,
      quantityReserved: r.blood_request.quantity_reserved,
      quantityIssued: r.blood_request.quantity_issued,
    },
  };
}

/** GET /bank_manager/reservations → { reservations, meta } (status: active | issued | cancelled | expired) */
export async function listReservations({ status, page } = {}) {
  const { data } = await api.get("/bank_manager/reservations", { params: clean({ status, page }) });
  return { reservations: data.reservations.map(toReservation), meta: data.meta };
}

/** POST /bank_manager/reservations/:id/release (FR-33: reason required, audited) */
export async function releaseReservation(id, reason) {
  const { data } = await api.post(`/bank_manager/reservations/${id}/release`, { reason });
  return toReservation(data.reservation);
}

/** GET /bank_manager/audit_events → { events, meta } — this bank's staff only */
export async function listBankActivity({ actionPrefix, page, perPage } = {}) {
  const { data } = await api.get("/bank_manager/audit_events", { params: clean({ action_prefix: actionPrefix, page, per_page: perPage }) });
  return {
    events: data.audit_events.map((e) => ({
      id: e.id, createdAt: e.created_at, action: e.action, outcome: e.outcome,
      actor: e.actor, entity: e.entity, reason: e.reason, details: e.details,
    })),
    meta: data.meta,
  };
}
