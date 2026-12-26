import "./RequestStatusBadge.css";

const STATUS_CONFIG = {
  submitted: { label: "Submitted", tone: "info" },
  under_review: { label: "Under review", tone: "info" },
  waiting_for_stock: { label: "Waiting for stock", tone: "warning" },
  partially_reserved: { label: "Partially reserved", tone: "warning" },
  reserved: { label: "Reserved", tone: "success" },
  partially_issued: { label: "Partially issued", tone: "warning" },
  fulfilled: { label: "Fulfilled", tone: "success" },
  rejected: { label: "Rejected", tone: "danger" },
  cancellation_requested: {
    label: "Cancellation requested",
    tone: "warning",
  },
  cancelled: { label: "Cancelled", tone: "danger" },
  closed_partially_fulfilled: {
    label: "Closed — partially fulfilled",
    tone: "default",
  },
};

export default function RequestStatusBadge({ status }) {
  const config = STATUS_CONFIG[status] ?? {
    label: "Unknown status",
    tone: "default",
  };

  return (
    <span
      className={`request-status-badge request-status-badge--${config.tone}`}
    >
      {config.label}
    </span>
  );
}