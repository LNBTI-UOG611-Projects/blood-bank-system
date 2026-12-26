import { useState } from "react";
import PasswordInput from "../../components/PasswordInput";
import PasswordStrength from "../../components/PasswordStrength";
import { Card } from "../../components/ui";
import useToast from "../../controllers/useToast";
import { changePassword } from "../../services/profile.service";
import { apiError } from "../../services/admin.service";

const EMPTY = { currentPassword: "", password: "", confirmPassword: "" };
const FIELD = { current_password: "currentPassword", password: "password", password_confirmation: "confirmPassword" };

/** Change my password: needs the current one; other devices are logged out afterwards. */
export default function ChangePasswordCard() {
  const toast = useToast();
  const [form, setForm] = useState(EMPTY);
  const [errors, setErrors] = useState({});
  const [saving, setSaving] = useState(false);

  const set = (e) => {
    const { name, value } = e.target;
    setForm((f) => ({ ...f, [name]: value }));
    setErrors((er) => ({ ...er, [name]: undefined }));
  };

  const validate = () => {
    const er = {};
    if (!form.currentPassword) er.currentPassword = "Enter your current password";
    if (form.password.length < 8) er.password = "Use at least 8 characters";
    else if (!/[A-Za-z]/.test(form.password) || !/\d/.test(form.password)) er.password = "Use at least one letter and one number";
    else if (form.password === form.currentPassword) er.password = "Choose a new password, not the current one";
    if (form.confirmPassword !== form.password) er.confirmPassword = "The passwords do not match";
    return er;
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const er = validate();
    setErrors(er);
    if (Object.keys(er).length) return;

    setSaving(true);
    try {
      await changePassword(form);
      toast.success("Password changed", "Other devices were logged out. This one stays logged in.");
      setForm(EMPTY);
    } catch (err) {
      const { message, fields } = apiError(err);
      const mapped = Object.fromEntries(Object.entries(fields).map(([k, v]) => [FIELD[k] || k, v]));
      setErrors(mapped);
      if (!Object.keys(mapped).length) toast.error("Could not change the password", message);
    }
    setSaving(false);
  };

  return (
    <Card title="Change password" icon="key">
      <form className="modal-form" onSubmit={handleSubmit} noValidate>
        <PasswordInput label="Current password" name="currentPassword" autoComplete="current-password"
          value={form.currentPassword} error={errors.currentPassword} onChange={set} />
        <div className="field-row">
          <PasswordInput label="New password" name="password" autoComplete="new-password"
            value={form.password} error={errors.password} onChange={set} />
          <PasswordInput label="Confirm new password" name="confirmPassword" autoComplete="new-password"
            value={form.confirmPassword} error={errors.confirmPassword} onChange={set} />
        </div>
        <PasswordStrength password={form.password} />
        <div className="modal-actions">
          <button type="submit" className="btn btn--primary" disabled={saving}>
            {saving && <span className="spinner" aria-hidden="true" />}
            Change password
          </button>
        </div>
      </form>
    </Card>
  );
}
