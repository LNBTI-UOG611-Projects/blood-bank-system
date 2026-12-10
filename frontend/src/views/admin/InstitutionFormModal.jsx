import { useState } from "react";
import Modal from "../../components/Modal";
import FormField from "../../components/FormField";
import { DISTRICTS } from "../../utils/options";
import { BANK_TYPE_LABELS, INSTITUTION_KIND_LABELS } from "../../utils/roles";
import { apiError, createInstitution, updateInstitution } from "../../services/admin.service";

const KIND_OPTIONS = Object.entries(INSTITUTION_KIND_LABELS).map(([value, label]) => ({ value, label }));
const BANK_TYPE_OPTIONS = Object.entries(BANK_TYPE_LABELS).map(([value, label]) => ({ value, label }));
const PHONE = /^0\d{9}$/;

/** Add a blood bank or hospital, or edit one. The kind cannot change after it is created. */
export default function InstitutionFormModal({ institution, defaultKind, onSaved, onClose }) {
  const editing = Boolean(institution);
  const [form, setForm] = useState({
    name: institution?.name || "",
    kind: institution?.kind || defaultKind || "",
    district: institution?.district || "",
    phone: institution?.phone || "",
    bankType: institution?.bankType || "",
  });
  const [errors, setErrors] = useState({});
  const [message, setMessage] = useState("");
  const [saving, setSaving] = useState(false);

  const set = (field) => (e) => {
    setForm((f) => ({ ...f, [field]: e.target.value, ...(field === "kind" ? { bankType: "" } : {}) }));
    setErrors((er) => ({ ...er, [field]: undefined }));
  };

  const validate = () => {
    const er = {};
    if (!form.name.trim()) er.name = "Enter the name";
    if (!form.kind) er.kind = "Choose blood bank or hospital";
    if (!form.district) er.district = "Choose the district";
    if (form.phone && !PHONE.test(form.phone.replace(/\s/g, ""))) er.phone = "Use 10 digits, e.g. 0112345678";
    return er;
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const er = validate();
    setErrors(er);
    if (Object.keys(er).length) return;

    setSaving(true);
    setMessage("");
    const payload = { ...form, name: form.name.trim(), phone: form.phone.replace(/\s/g, "") };
    try {
      const saved = editing ? await updateInstitution(institution.id, payload) : await createInstitution(payload);
      onSaved(saved, editing);
    } catch (err) {
      const { message: msg, fields } = apiError(err);
      setErrors(fields);
      setMessage(msg);
      setSaving(false);
    }
  };

  const kindLabel = INSTITUTION_KIND_LABELS[form.kind]?.toLowerCase() || "place";

  return (
    <Modal title={editing ? `Edit ${kindLabel}` : `Add a ${kindLabel}`} onClose={onClose}
      description={editing ? "The type (blood bank / hospital) cannot be changed." : "Synthetic data only: no real contact details."}>
      <form className="modal-form" onSubmit={handleSubmit} noValidate>
        {message && <p className="alert alert--error" role="alert">{message}</p>}
        {!editing && (
          <FormField label="Type" name="kind" as="select" options={KIND_OPTIONS} placeholder="Blood bank or hospital"
            value={form.kind} error={errors.kind} onChange={set("kind")} />
        )}
        <FormField label="Name" name="name" icon="building" placeholder="e.g. Galle Blood Bank (synthetic)"
          value={form.name} error={errors.name} onChange={set("name")} />
        <div className="field-row">
          <FormField label="District" name="district" as="select" options={DISTRICTS} placeholder="Choose a district"
            value={form.district} error={errors.district} onChange={set("district")} />
          <FormField label="Phone (optional)" name="phone" type="tel" inputMode="numeric" placeholder="0112345678"
            value={form.phone} error={errors.phone} onChange={set("phone")} />
        </div>
        {form.kind === "blood_bank" && (
          <FormField label="Bank type (optional)" name="bankType" as="select" options={BANK_TYPE_OPTIONS}
            placeholder="Not set" value={form.bankType} error={errors.bankType} onChange={set("bankType")} />
        )}
        <div className="modal-actions">
          <button type="button" className="btn btn--ghost" onClick={onClose}>Cancel</button>
          <button type="submit" className="btn btn--primary" disabled={saving}>
            {saving && <span className="spinner" aria-hidden="true" />}
            {editing ? "Save changes" : `Add ${kindLabel}`}
          </button>
        </div>
      </form>
    </Modal>
  );
}
