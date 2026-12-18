import { useState } from "react";
import Modal from "../../components/Modal";
import FormField from "../../components/FormField";
import Icon from "../../components/Icon";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { apiError, createLink, listLinks, removeLink } from "../../services/admin.service";

/**
 * FR-25: which blood banks a hospital may request from (or which hospitals a bank serves).
 * Removing a link asks for a reason; the link is switched off, not deleted, so history stays.
 */
export default function LinksModal({ institution, institutions, onClose }) {
  const toast = useToast();
  const isHospital = institution.kind === "hospital";
  const [reload, setReload] = useState(0);
  const [adding, setAdding] = useState("");
  const [removing, setRemoving] = useState(null); // link id being removed
  const [reason, setReason] = useState("");
  const [busy, setBusy] = useState(false);

  const filter = isHospital ? { hospitalId: institution.id } : { bloodBankId: institution.id };
  const links = useLoader(() => listLinks({ ...filter, status: "active" }), `${institution.id}-${reload}`);
  const list = links.data || [];

  const otherKind = isHospital ? "blood_bank" : "hospital";
  const linkedIds = new Set(list.map((l) => (isHospital ? l.bloodBank.id : l.hospital.id)));
  const options = (institutions || [])
    .filter((i) => i.kind === otherKind && i.active && !linkedIds.has(i.id))
    .map((i) => ({ value: String(i.id), label: `${i.name}${i.district ? ` · ${i.district}` : ""}` }));

  const handleAdd = async (e) => {
    e.preventDefault();
    if (!adding) return;
    setBusy(true);
    try {
      const [hospitalId, bankId] = isHospital ? [institution.id, adding] : [adding, institution.id];
      await createLink(hospitalId, bankId);
      toast.success("Link added", isHospital ? "This hospital can now request from that blood bank." : "That hospital can now request from this blood bank.");
      setAdding("");
      setReload((n) => n + 1);
    } catch (err) {
      toast.error("Could not add the link", apiError(err).message);
    }
    setBusy(false);
  };

  const handleRemove = async (e) => {
    e.preventDefault();
    if (!reason.trim()) {
      toast.error("Reason needed", "Please say why the link is removed. It is saved in the audit log.");
      return;
    }
    setBusy(true);
    try {
      await removeLink(removing, reason.trim());
      toast.success("Link removed", "New requests between these two are no longer allowed.");
      setRemoving(null);
      setReason("");
      setReload((n) => n + 1);
    } catch (err) {
      toast.error("Could not remove the link", apiError(err).message);
    }
    setBusy(false);
  };

  return (
    <Modal
      title={isHospital ? "Blood banks this hospital can use" : "Hospitals this blood bank serves"}
      description={institution.name}
      onClose={onClose}
      size="lg"
    >
      {links.loading && !links.data && <p className="table-message">Loading…</p>}
      {!links.loading && !list.length && (
        <p className="alert alert--info">
          <strong>No links yet.</strong> {isHospital ? "This hospital cannot send blood requests until it is linked to a blood bank." : "No hospital can request from this bank yet."}
        </p>
      )}

      <ul className="link-list">
        {list.map((l) => {
          const other = isHospital ? l.bloodBank : l.hospital;
          return (
            <li key={l.id}>
              <span><Icon name="link" /> <strong>{other.name}</strong></span>
              {removing === l.id ? (
                <form onSubmit={handleRemove}>
                  <FormField label="Reason for removing" name="reason" placeholder="e.g. Service agreement ended"
                    value={reason} onChange={(e) => setReason(e.target.value)} />
                  <div className="modal-actions">
                    <button type="button" className="btn btn--ghost btn--sm" onClick={() => setRemoving(null)}>Cancel</button>
                    <button type="submit" className="btn btn--danger btn--sm" disabled={busy}>Remove link</button>
                  </div>
                </form>
              ) : (
                <button type="button" className="btn btn--danger btn--sm" onClick={() => { setRemoving(l.id); setReason(""); }}
                  aria-label={`Remove link to ${other.name}`}>
                  Remove
                </button>
              )}
            </li>
          );
        })}
      </ul>

      <form className="link-add" onSubmit={handleAdd}>
        <FormField label={isHospital ? "Add a blood bank" : "Add a hospital"} name="add" as="select" options={options}
          placeholder={options.length ? "Choose…" : "Nothing left to link"} value={adding}
          onChange={(e) => setAdding(e.target.value)} />
        <button type="submit" className="btn btn--primary" disabled={!adding || busy}>
          <Icon name="link" /> Link
        </button>
      </form>
    </Modal>
  );
}
