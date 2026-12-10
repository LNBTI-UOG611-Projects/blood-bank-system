import { useState } from "react";
import Modal from "../../components/Modal";
import FormField from "../../components/FormField";
import { ROLES, INSTITUTION_KIND_FOR_ROLE, INSTITUTION_KIND_LABELS } from "../../utils/roles";
import { apiError, createUser, updateUser } from "../../services/admin.service";

const ROLE_OPTIONS = Object.entries(ROLES).map(([value, r]) => ({ value, label: r.label }));
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

/**
 * Add a new account, or edit name / role / institution of an existing one.
 * Staff roles must pick an institution of the right kind (same rule as the API).
 */
export default function UserFormModal({ user, isSelf, institutions, onSaved, onClose }) {
  const editing = Boolean(user);
  const [form, setForm] = useState({
    fullName: user?.fullName || "",
    email: user?.email || "",
    role: user?.role || "",
    institutionId: user?.institution?.id ? String(user.institution.id) : "",
  });
  const [errors, setErrors] = useState({});
  const [message, setMessage] = useState("");
  const [saving, setSaving] = useState(false);

  const kind = INSTITUTION_KIND_FOR_ROLE[form.role];
  const choices = (institutions || [])
    .filter((i) => i.kind === kind && (i.active || String(i.id) === form.institutionId))
    .map((i) => ({ value: String(i.id), label: i.active ? i.name : `${i.name} (inactive)` }));

  const set = (field) => (e) => {
    const value = e.target.value;
    setForm((f) => {
      const next = { ...f, [field]: value };
      // A new role may need a different kind of institution (or none)
      if (field === "role" && INSTITUTION_KIND_FOR_ROLE[value] !== INSTITUTION_KIND_FOR_ROLE[f.role]) {
        next.institutionId = "";
      }
      return next;
    });
    setErrors((er) => ({ ...er, [field]: undefined }));
  };

  const validate = () => {
    const er = {};
    if (!form.fullName.trim()) er.fullName = "Enter the full name";
    if (!editing && !EMAIL.test(form.email.trim())) er.email = "Enter a valid email address";
    if (!form.role) er.role = "Choose a role";
    if (kind && !form.institutionId) er.institutionId = `Choose a ${INSTITUTION_KIND_LABELS[kind].toLowerCase()}`;
    return er;
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const er = validate();
    setErrors(er);
    if (Object.keys(er).length) return;

    setSaving(true);
    setMessage("");
    const payload = { ...form, fullName: form.fullName.trim(), email: form.email.trim(), institutionId: kind ? form.institutionId : null };
    try {
      if (editing) {
        const saved = await updateUser(user.id, payload);
        onSaved({ user: saved });
      } else {
        const result = await createUser(payload);
        onSaved(result); // { user, temporaryPassword }
      }
    } catch (err) {
      const { message: msg, fields } = apiError(err);
      setErrors(fields);
      setMessage(msg);
      setSaving(false);
    }
  };

  return (
    <Modal
      title={editing ? "Edit account" : "Add a user"}
      description={editing ? user.email : "A temporary password is created for them. You will see it once."}
      onClose={onClose}
    >
      <form className="modal-form" onSubmit={handleSubmit} noValidate>
        {message && (
          <p className="alert alert--error" role="alert">
            {message}
          </p>
        )}
        <FormField label="Full name" name="fullName" icon="user" placeholder="e.g. Synthetic Nimal Perera"
          value={form.fullName} error={errors.fullName} onChange={set("fullName")} />
        {!editing && (
          <FormField label="Email (used to log in)" name="email" type="email" icon="mail" placeholder="name@bbms.test"
            autoComplete="off" value={form.email} error={errors.email} onChange={set("email")} />
        )}
        <FormField label="Role" name="role" as="select" options={ROLE_OPTIONS} placeholder="Choose a role"
          value={form.role} error={errors.role} onChange={set("role")} disabled={isSelf}
          hint={isSelf ? "You cannot change your own role." : undefined} />
        {kind && (
          <FormField label={INSTITUTION_KIND_LABELS[kind]} name="institutionId" as="select" options={choices}
            placeholder={`Choose a ${INSTITUTION_KIND_LABELS[kind].toLowerCase()}`}
            value={form.institutionId} error={errors.institutionId} onChange={set("institutionId")}
            hint={choices.length ? undefined : "No active one yet. Add it under Banks & hospitals first."} />
        )}
        {editing && (form.role !== user.role || form.institutionId !== String(user.institution?.id || "")) && (
          <p className="alert alert--info">
            <strong>Note:</strong> changing the role or institution logs this person out everywhere, so their next
            login gets the new permissions.
          </p>
        )}
        <div className="modal-actions">
          <button type="button" className="btn btn--ghost" onClick={onClose}>
            Cancel
          </button>
          <button type="submit" className="btn btn--primary" disabled={saving}>
            {saving && <span className="spinner" aria-hidden="true" />}
            {editing ? "Save changes" : "Create account"}
          </button>
        </div>
      </form>
    </Modal>
  );
}
