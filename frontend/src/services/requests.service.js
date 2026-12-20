import { REQUEST_FIXTURES } from "./hospitalRequester.fixtures.js";

const COMPONENT_LABELS = {
  whole_blood: "Whole blood",
  red_cells: "Red cells",
  plasma: "Plasma",
  platelets: "Platelets",
};

const TERMINAL_STATUSES = new Set([
  "fulfilled",
  "rejected",
  "cancelled",
  "closed_partially_fulfilled",
]);

let requests = structuredClone(REQUEST_FIXTURES);
const submissions = new Map();

function mapRequest(request) {
  return {
    ...structuredClone(request),
    componentLabel:
      request.componentLabel ??
      COMPONENT_LABELS[request.componentType] ??
      "Unknown component",
  };
}

function validationError(fieldErrors) {
  const error = new Error("Check the highlighted fields and try again.");
  error.status = 422;
  error.fieldErrors = fieldErrors;
  return error;
}

function containsIdentifyingText(value) {
  if (!value) return false;

  return /\b(patient|nic|national\s+id|passport)\b|\b\d{9}[vx]\b|\b\d{12}\b/i.test(
    value,
  );
}

export async function listRequests() {
  return requests.map(mapRequest);
}

export async function getRequest(id) {
  const request = requests.find((item) => item.id === String(id));
  if (!request) {
    const error = new Error("Request was not found.");
    error.status = 404;
    throw error;
  }

  return mapRequest(request);
}

export async function createRequest(payload, { idempotencyKey } = {}) {
  if (idempotencyKey && submissions.has(idempotencyKey)) {
    return mapRequest(submissions.get(idempotencyKey));
  }

  const fieldErrors = {};
  const quantity = Number(payload.quantityRequested);

  if (!payload.ward?.trim()) fieldErrors.ward = "Enter a ward or request purpose.";
  if (!payload.neededBy) fieldErrors.neededBy = "Choose when the blood is needed.";
  if (!payload.bloodGroup) fieldErrors.bloodGroup = "Select a blood group.";
  if (!COMPONENT_LABELS[payload.componentType]) {
    fieldErrors.componentType = "Select a component.";
  }
  if (!Number.isInteger(quantity) || quantity <= 0) {
    fieldErrors.quantityRequested = "Quantity must be a positive whole number.";
  }
  if (!["high", "standard"].includes(payload.urgency)) {
    fieldErrors.urgency = "Select High or Standard urgency.";
  }
  if (
    payload.referenceCode &&
    !/^[A-Za-z0-9-]{1,30}$/.test(payload.referenceCode.trim())
  ) {
    fieldErrors.referenceCode =
      "Use 1–30 letters, numbers or dashes only.";
  } else if (containsIdentifyingText(payload.referenceCode)) {
    fieldErrors.referenceCode = "Use a non-identifying internal reference only.";
  }
  if (containsIdentifyingText(payload.note)) {
    fieldErrors.note = "Remove patient or personal identifiers from the note.";
  }

  if (Object.keys(fieldErrors).length > 0) throw validationError(fieldErrors);

  const submittedAt = new Date().toISOString();
  const request = {
    id: String(Math.max(...requests.map((item) => Number(item.id))) + 1),
    submittedAt,
    neededBy: payload.neededBy,
    bloodGroup: payload.bloodGroup,
    componentType: payload.componentType,
    quantityRequested: quantity,
    quantityReserved: 0,
    quantityIssued: 0,
    quantityRemaining: quantity,
    urgency: payload.urgency,
    status: "submitted",
    ward: payload.ward.trim(),
    referenceCode: payload.referenceCode.trim(),
    note: payload.note.trim(),
    history: [{ status: "submitted", at: submittedAt }],
  };

  requests = [request, ...requests];
  if (idempotencyKey) submissions.set(idempotencyKey, request);
  return mapRequest(request);
}

export async function cancelRequest(id) {
  const index = requests.findIndex((item) => item.id === String(id));
  if (index < 0) return getRequest(id);

  const current = requests[index];
  if (
    TERMINAL_STATUSES.has(current.status) ||
    current.status === "cancellation_requested" ||
    current.quantityIssued > 0
  ) {
    const error = new Error("This request can no longer be cancelled.");
    error.status = 409;
    throw error;
  }

  const immediate =
    ["submitted", "under_review"].includes(current.status) &&
    current.quantityReserved === 0 &&
    current.quantityIssued === 0;
  const status = immediate ? "cancelled" : "cancellation_requested";
  const updated = {
    ...current,
    status,
    history: [...current.history, { status, at: new Date().toISOString() }],
  };

  requests = requests.map((item, itemIndex) =>
    itemIndex === index ? updated : item,
  );
  return mapRequest(updated);
}
