// Exact values from the shared database schema v1 — the SAME strings as the database CHECK constraints
// and the backend models (backend/app/models/*.rb). Use these instead of typing a status by hand,
// so screens, API and database can never drift apart when we join the branches.
//
//   import { REQUEST_STATUSES, statusLabel } from "../../utils/schema";
//   <StatusBadge kind="request" value={request.status} />
//
// tone = the badge colour: red | teal | blue | amber | green | gray | purple

export const BLOOD_GROUPS = ["A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"];

export const COMPONENTS = {
  whole_blood: "Whole blood",
  red_cells: "Red cells",
  plasma: "Plasma",
  platelets: "Platelets",
};
export const COMPONENT_KEYS = Object.keys(COMPONENTS);

export const URGENCIES = {
  high: { label: "High", tone: "red" },
  standard: { label: "Standard", tone: "blue" },
};

// blood_units.status (PRD §5.2)
export const UNIT_STATUSES = {
  pending_screening: { label: "Pending screening", tone: "amber" },
  available: { label: "Available", tone: "teal" },
  reserved: { label: "Reserved", tone: "blue" },
  issued: { label: "Issued", tone: "purple" },
  discarded: { label: "Discarded", tone: "gray" },
  expired: { label: "Expired", tone: "gray" },
  quarantined: { label: "Quarantined", tone: "red" },
};

// blood_units.screening_status and screening_events.status
export const SCREENING_STATUSES = {
  pending: { label: "Pending", tone: "amber" },
  passed: { label: "Passed", tone: "teal" },
  failed: { label: "Failed", tone: "red" },
};

// blood_requests.status (PRD §5.3)
export const REQUEST_STATUSES = {
  submitted: { label: "Submitted", tone: "blue" },
  under_review: { label: "Under review", tone: "blue" },
  waiting_for_stock: { label: "Waiting for stock", tone: "amber" },
  partially_reserved: { label: "Partially reserved", tone: "amber" },
  reserved: { label: "Reserved", tone: "teal" },
  partially_issued: { label: "Partially issued", tone: "amber" },
  fulfilled: { label: "Fulfilled", tone: "green" },
  rejected: { label: "Rejected", tone: "red" },
  cancellation_requested: { label: "Cancellation requested", tone: "purple" },
  cancelled: { label: "Cancelled", tone: "gray" },
  closed_partially_fulfilled: { label: "Closed – partly fulfilled", tone: "gray" },
};

// reservations.status
export const RESERVATION_STATUSES = {
  active: { label: "Active", tone: "blue" },
  issued: { label: "Issued", tone: "purple" },
  cancelled: { label: "Released", tone: "gray" },
  expired: { label: "Expired", tone: "gray" },
};

// blood_camps.status (FR-09)
export const CAMP_STATUSES = {
  draft: { label: "Draft", tone: "gray" },
  pending_approval: { label: "Waiting for approval", tone: "amber" },
  published: { label: "Published", tone: "teal" },
  completed: { label: "Completed", tone: "green" },
  cancelled: { label: "Cancelled", tone: "gray" },
};

// appointments.status
export const APPOINTMENT_STATUSES = {
  booked: { label: "Booked", tone: "blue" },
  attended: { label: "Attended", tone: "green" },
  cancelled: { label: "Cancelled", tone: "gray" },
  no_show: { label: "No-show", tone: "amber" },
};

// camp_sponsorships.status (PRD §5.4) — never any money fields (AC-07)
export const SPONSORSHIP_STATUSES = {
  proposed: { label: "Proposed", tone: "blue" },
  accepted: { label: "Accepted", tone: "teal" },
  declined: { label: "Declined", tone: "gray" },
  withdrawn: { label: "Withdrawn", tone: "gray" },
  fulfilled: { label: "Fulfilled", tone: "green" },
};

// sms_logs.status — "delivered" is SIMULATED only (FR-38)
export const SMS_STATUSES = {
  queued: { label: "Queued", tone: "blue" },
  delivered: { label: "Delivered (simulated)", tone: "teal" },
  failed: { label: "Failed", tone: "red" },
  suppressed: { label: "Suppressed", tone: "gray" },
  replied: { label: "Replied", tone: "green" },
};

// sms_campaigns.status (FR-37, FR-38)
export const CAMPAIGN_STATUSES = {
  draft: { label: "Draft", tone: "gray" },
  approved: { label: "Approved", tone: "blue" },
  sending: { label: "Sending (simulated)", tone: "amber" },
  completed: { label: "Completed", tone: "green" },
  cancelled: { label: "Cancelled", tone: "gray" },
};

// sms_campaigns.campaign_type
export const CAMPAIGN_TYPES = {
  call_up: "Call-up",
  camp_notice: "Camp notice",
};

// donors.status
// donors.status (active | inactive) + "deferred", which the API derives from a deferral active today (FR-23)
export const DONOR_STATUSES = {
  active: { label: "Active", tone: "green" },
  deferred: { label: "Deferred", tone: "amber" },
  inactive: { label: "Inactive", tone: "gray" },
};

// Why a donor is not a call-up candidate (backend Campaigns::Candidates, FR-37). A donor can have several.
export const CANDIDATE_EXCLUSIONS = {
  donated_recently: "Donated too recently",
  no_consent: "No SMS consent",
  do_not_contact: "Asked not to be contacted",
  paused: "Call-ups paused",
  deferred: "Deferred today",
  inactive: "Record closed",
};

// donor_deferrals.category_code: synthetic codes, never a medical narrative (backend DonorDeferral::CATEGORY_CODES)
export const DEFERRAL_CATEGORIES = {
  temporary: "Temporary",
  short_interval: "Short interval",
  travel: "Travel",
  review: "Needs review",
  other: "Other",
};

// sms_logs.response (the donor's reply)
export const SMS_RESPONSES = {
  accepted: { label: "Will donate", tone: "green" },
  declined: { label: "Can't donate", tone: "gray" },
};

// rule_sets.status (FR-45)
export const RULE_SET_STATUSES = {
  draft: { label: "Draft", tone: "amber" },
  active: { label: "Active", tone: "teal" },
  retired: { label: "Retired", tone: "gray" },
};

// Sri Lanka's 25 districts (donors.district, blood_camps.district)
export const DISTRICTS = [
  "Ampara", "Anuradhapura", "Badulla", "Batticaloa", "Colombo", "Galle", "Gampaha", "Hambantota", "Jaffna",
  "Kalutara", "Kandy", "Kegalle", "Kilinochchi", "Kurunegala", "Mannar", "Matale", "Matara", "Monaragala",
  "Mullaitivu", "Nuwara Eliya", "Polonnaruwa", "Puttalam", "Ratnapura", "Trincomalee", "Vavuniya",
];

// <StatusBadge kind="…"> looks the value up here
export const STATUS_SETS = {
  unit: UNIT_STATUSES,
  screening: SCREENING_STATUSES,
  request: REQUEST_STATUSES,
  reservation: RESERVATION_STATUSES,
  camp: CAMP_STATUSES,
  appointment: APPOINTMENT_STATUSES,
  sponsorship: SPONSORSHIP_STATUSES,
  sms: SMS_STATUSES,
  ruleSet: RULE_SET_STATUSES,
  campaign: CAMPAIGN_STATUSES,
  donor: DONOR_STATUSES,
  response: SMS_RESPONSES,
  urgency: URGENCIES,
};

/** statusLabel("request", "waiting_for_stock") → "Waiting for stock" */
export function statusLabel(kind, value) {
  return STATUS_SETS[kind]?.[value]?.label || value;
}

// Rows per page on list screens (admin, bank manager, medical officer). Sent as ?per_page=.
export const PAGE_SIZE = 10;
