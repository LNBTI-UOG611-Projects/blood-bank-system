import "./SponsorStatusBadge.css";

const LABELS = {
  proposed: "Proposed",
  accepted: "Accepted",
  declined: "Declined",
  withdrawn: "Withdrawn",
  fulfilled: "Fulfilled",
};

export default function SponsorStatusBadge({ status }) {
  return (
    <span className={`sponsor-status sponsor-status--${status}`}>
      {LABELS[status] || status}
    </span>
  );
}
