import { useState } from "react";
import Modal from "./Modal";
import FormField from "./FormField";

/**
 * Asks for a reason before a serious action (disable, deactivate, remove a link …).
 * The reason is saved in the audit log (FR-42).
 */
export default function ReasonModal({ title, description, confirmLabel, onConfirm, onClose }) {
  const [reason, setReason] = useState("");
  const [error, setError] = useState("");
  const [saving, setSaving] = useState(false);

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!reason.trim()) {
      setError("Please give a reason. It is saved in the audit log.");
      return;
    }
    setSaving(true);
    const ok = await onConfirm(reason.trim());
    if (!ok) setSaving(false); // stay open so the person can try again
  };

  return (
    <Modal title={title} description={description} onClose={onClose} size="sm">
      <form className="modal-form" onSubmit={handleSubmit} noValidate>
        <FormField
          label="Reason"
          as="textarea"
          name="reason"
          placeholder="e.g. Moved to another blood bank"
          value={reason}
          error={error}
          onChange={(e) => {
            setReason(e.target.value);
            setError("");
          }}
        />
        <div className="modal-actions">
          <button type="button" className="btn btn--ghost" onClick={onClose}>
            Cancel
          </button>
          <button type="submit" className="btn btn--primary" disabled={saving}>
            {saving && <span className="spinner" aria-hidden="true" />}
            {confirmLabel}
          </button>
        </div>
      </form>
    </Modal>
  );
}
