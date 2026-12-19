import { useState } from "react";
import Checkbox from "../../components/Checkbox";
import FormField from "../../components/FormField";
import Modal from "../../components/Modal";
import useToast from "../../controllers/useToast";
import { apiError } from "../../services/admin.service";
import { updateOfficerDonor } from "../../services/medicalOfficer.service";

const FLAGS = ["status", "doNotContact", "callupSuppressed"]; // changes that need a reason (audit log)

/**
 * Medical Officer edits a donor record (FR-07, FR-37). SMS consent and blood group are read-only here:
 * only the donor gives or withdraws consent, and the blood group comes from the laboratory process.
 * onSaved(updatedDonor) after a successful save.
 */
export default function DonorEditModal({ donor, districts, onSaved, onClose }) {
  const toast = useToast();
  const start = {
    fullName: donor.fullName, phone: donor.phone, district: donor.district,
    status: donor.status === "inactive" ? "inactive" : "active",
    doNotContact: donor.doNotContact, callupSuppressed: donor.callupSuppressed,
  };
  const [form, setForm] = useState(start);
  const [reason, setReason] = useState("");
  const [errors, setErrors] = useState({});
  const [saving, setSaving] = useState(false);

  const changes = Object.fromEntries(Object.entries(form).filter(([k, v]) => (typeof v === "string" ? v.trim() : v) !== start[k]));
  const needsReason = FLAGS.some((k) => k in changes);

  const set = (field) => (e) => {
    const value = e.target.type === "checkbox" ? e.target.checked : e.target.value;
    setForm((f) => ({ ...f, [field]: value }));
    setErrors((er) => ({ ...er, [field]: undefined, base: undefined }));
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const found = {};
    if (!form.fullName.trim()) found.fullName = "Enter the donor's name";
    if (!/^\+?[0-9 ]{9,15}$/.test(form.phone.trim())) found.phone = "Enter a phone number (9–15 digits)";
    if (!form.district.trim()) found.district = "Enter the district";
    if (needsReason && reason.trim().length < 5) found.reason = "Give a reason of at least 5 characters (it goes to the audit log)";
    if (!Object.keys(changes).length) found.base = "Nothing to save: no field was changed.";
    setErrors(found);
    if (Object.keys(found).length) return;

    setSaving(true);
    try {
      const trimmed = Object.fromEntries(Object.entries(changes).map(([k, v]) => [k, typeof v === "string" ? v.trim() : v]));
      const saved = await updateOfficerDonor(donor.id, trimmed, reason.trim() || undefined);
      toast.success("Donor record saved", `${saved.fullName}'s record was updated.`);
      onSaved(saved);
    } catch (err) {
      const { message, fields } = apiError(err);
      setErrors({ base: message, ...(fields || {}) });
      setSaving(false);
    }
  };

  return (
    <Modal title={`Edit ${donor.fullName}`} onClose={onClose}
      description={`${donor.donorCode}. Every change is recorded in the audit log (field names only, not the values).`}>
      <form className="modal-form" onSubmit={handleSubmit} noValidate>
        {errors.base && <p className="alert alert--error" role="alert">{errors.base}</p>}

        <div className="edit-grid">
          <FormField label="Full name" name="fullName" value={form.fullName} error={errors.fullName} onChange={set("fullName")} />
          <FormField label="Phone" name="phone" type="tel" inputMode="tel" value={form.phone} error={errors.phone} onChange={set("phone")} />
          <FormField label="District" name="district" value={form.district} error={errors.district} onChange={set("district")}
            list="donor-districts" />
          <FormField label="Record status" name="status" as="select" value={form.status} onChange={set("status")}
            options={[{ value: "active", label: "Active" }, { value: "inactive", label: "Inactive (record closed)" }]} />
        </div>
        <datalist id="donor-districts">
          {districts.map((d) => <option key={d} value={d} />)}
        </datalist>

        <fieldset className="edit-flags">
          <legend>Contact for call-ups</legend>
          <Checkbox label="Do not contact (the donor asked not to be contacted)" name="doNotContact"
            checked={form.doNotContact} onChange={set("doNotContact")} />
          <Checkbox label="Pause call-ups (minimal suppression flag)" name="callupSuppressed"
            checked={form.callupSuppressed} onChange={set("callupSuppressed")} />
          <p className="edit-note">
            SMS consent: <strong>{donor.smsConsent ? "Yes" : "No"}</strong>. Only the donor can give or withdraw it.
            Blood group <strong>{donor.bloodGroup || "not recorded"}</strong> comes from the laboratory and is not edited here.
          </p>
        </fieldset>

        <FormField label="Reason for the change" as="textarea" name="reason" value={reason} error={errors.reason}
          hint={needsReason ? "Needed: you changed the status or a contact flag." : "Optional for contact details."}
          onChange={(e) => { setReason(e.target.value); setErrors((er) => ({ ...er, reason: undefined })); }} />

        <div className="modal-actions">
          <button type="button" className="btn btn--ghost" onClick={onClose}>Cancel</button>
          <button type="submit" className="btn btn--primary" disabled={saving}>
            {saving && <span className="spinner" aria-hidden="true" />} Save changes
          </button>
        </div>
      </form>
    </Modal>
  );
}
