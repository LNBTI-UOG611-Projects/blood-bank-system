import { REQUEST_FIXTURES } from "./hospitalRequester.fixtures.js";
import api from "./api.js";

const USE_FIXTURES =
  typeof window === "undefined" ||
  import.meta.env.VITE_USE_FIXTURES === "true";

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

const API_FIELD_NAMES = {
  blood_bank_id: "bloodBankId",
  reference_code: "referenceCode",
  needed_by: "neededBy",
  blood_group: "bloodGroup",
  component_type: "componentType",
  quantity_requested: "quantityRequested",
};

export function mapApiRequest(request) {
  return mapRequest({
    id: String(request.id),
    submittedAt: request.submitted_at,
    neededBy: request.needed_by,
    bloodGroup: request.blood_group,
    componentType: request.component_type,
    quantityRequested: request.quantity_requested,
    quantityReserved: request.quantity_reserved,
    quantityIssued: request.quantity_issued,
    quantityRemaining: request.quantity_remaining,
    urgency: request.urgency,
    status: request.status,
    ward: request.ward ?? "",
    referenceCode: request.reference_code ?? "",
    note: request.note ?? "",
    rejectionReason: request.rejection_reason,
    cancellationReason: request.cancellation_reason,
    updatedAt: request.updated_at,
    history: request.history ?? [
      { status: request.status, at: request.updated_at ?? request.submitted_at },
    ],
  });
}

export function mapApiErrors(errors = {}) {
  return Object.fromEntries(
    Object.entries(errors).map(([field, messages]) => [
      API_FIELD_NAMES[field] ?? field,
      Array.isArray(messages) ? messages.join(", ") : String(messages),
    ]),
  );
}

function apiError(error) {
  const mapped = new Error(
    error.response?.data?.error || "The request could not be completed.",
  );
  mapped.status = error.response?.status;
  mapped.fieldErrors = mapApiErrors(error.response?.data?.errors);
  return mapped;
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
  if (!USE_FIXTURES) {
    try {
      const response = await api.get("/hospital_requester/requests");
      return response.data.blood_requests.map(mapApiRequest);
    } catch (error) {
      throw apiError(error);
    }
  }

  return requests.map(mapRequest);
}

export async function getRequest(id) {
  if (!USE_FIXTURES) {
    try {
      const response = await api.get(`/hospital_requester/requests/${id}`);
      return mapApiRequest(response.data.blood_request);
    } catch (error) {
      throw apiError(error);
    }
  }

  const request = requests.find((item) => item.id === String(id));
  if (!request) {
    const error = new Error("Request was not found.");
    error.status = 404;
    throw error;
  }

  return mapRequest(request);
}

export async function createRequest(payload, { idempotencyKey } = {}) {
  if (!USE_FIXTURES) {
    try {
      const response = await api.post(
        "/hospital_requester/requests",
        {
          blood_request: {
            blood_bank_id: payload.bloodBankId,
            ward: payload.ward,
            reference_code: payload.referenceCode,
            needed_by: payload.neededBy,
            blood_group: payload.bloodGroup,
            component_type: payload.componentType,
            quantity_requested: Number(payload.quantityRequested),
            urgency: payload.urgency,
            note: payload.note,
          },
        },
        { headers: { "Idempotency-Key": idempotencyKey } },
      );
      return mapApiRequest(response.data.blood_request);
    } catch (error) {
      throw apiError(error);
    }
  }

  if (idempotencyKey && submissions.has(idempotencyKey)) {
    return mapRequest(submissions.get(idempotencyKey));
  }

  const fieldErrors = {};
  const quantity = Number(payload.quantityRequested);

  if (!payload.ward?.trim()) fieldErrors.ward = "Enter a ward or request purpose.";
  if (!payload.bloodBankId) fieldErrors.bloodBankId = "Select an assigned blood bank.";
  if (!payload.neededBy) fieldErrors.neededBy = "Choose when the blood is needed.";
  else if (new Date(payload.neededBy) <= new Date()) {
    fieldErrors.neededBy = "Needed-by time must be in the future.";
  }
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

export async function cancelRequest(id, reason = "") {
  if (!USE_FIXTURES) {
    try {
      const response = await api.post(
        `/hospital_requester/requests/${id}/cancel`,
        { reason },
      );
      return mapApiRequest(response.data.blood_request);
    } catch (error) {
      throw apiError(error);
    }
  }

  const index = requests.findIndex((item) => item.id === String(id));
  if (index < 0) return getRequest(id);

  const current = requests[index];
  if (!reason.trim()) {
    throw validationError({ cancellationReason: "Enter a cancellation reason." });
  }
  if (
    TERMINAL_STATUSES.has(current.status) ||
    current.status === "cancellation_requested"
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
    cancellationReason: reason.trim(),
    history: [...current.history, { status, at: new Date().toISOString() }],
  };

  requests = requests.map((item, itemIndex) =>
    itemIndex === index ? updated : item,
  );
  return mapRequest(updated);
}
