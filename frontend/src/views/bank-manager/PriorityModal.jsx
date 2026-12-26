import { useState } from "react";
import FormField from "../../components/FormField";
import Modal from "../../components/Modal";
import { BloodGroupChip, StatusBadge } from "../../components/ui";
import { COMPONENTS, URGENCIES } from "../../utils/schema";

/**
 * FR-29: change a request's urgency with a reason. The request goes to the END of its new tier.
 * onConfirm(urgency, reason) returns true when saved.
 */
export default function PriorityModal({ request, onConfirm, onClose }) {
  const next = request.urgency === "high" ? "standard" : "high";
  const [reason, setReason] = useState("");
  const [error, setError] = useState("");
  const [saving, setSaving] = useState(false);

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (reason.trim().length < 5) {
      setError("Give a reason of at least 5 characters. It is saved in the audit log.");
      return;
    }
    setSaving(true);
    const ok = await onConfirm(next, reason.trim());
    if (!ok) setSaving(false);
  };

  return (
    <Modal title={`Change priority to ${URGENCIES[next].label}`} size="sm" onClose={onClose}
      description="Only a blood bank manager can do this. The request moves to the end of the new priority group, and the change is recorded.">
      <form className="modal-form" onSubmit={handleSubmit} noValidate>
        <p className="priority-summary">
          <BloodGroupChip group={request.bloodGroup} /> {COMPONENTS[request.componentType]} × {request.quantityRequested}
          {" · "}{request.hospitalName}
          <span className="priority-summary__change">
            <StatusBadge kind="urgency" value={request.urgency} /> → <StatusBadge kind="urgency" value={next} />
          </span>
        </p>
        <FormField label="Reason" as="textarea" name="reason" placeholder="e.g. Theatre confirmed an emergency case"
          value={reason} error={error} onChange={(e) => { setReason(e.target.value); setError(""); }} />
        <div className="modal-actions">
          <button type="button" className="btn btn--ghost" onClick={onClose}>Cancel</button>
          <button type="submit" className="btn btn--primary" disabled={saving}>
            {saving && <span className="spinner" aria-hidden="true" />}
            Change to {URGENCIES[next].label}
          </button>
        </div>
      </form>
    </Modal>
  );
}
