import { useContext, useState } from "react";
import { Link, Navigate, useNavigate } from "react-router-dom";
import { AuthContext } from "../../context/AuthContext.js";
import "./SponsorRegistrationPage.css";

const EMPTY_FORM = {
  sponsor_type: "organisation",
  organisation_name: "",
  contact_person: "",
  phone: "",
  full_name: "",
  email: "",
  password: "",
  password_confirmation: "",
};

export default function SponsorRegistrationPage() {
  const auth = useContext(AuthContext);
  const navigate = useNavigate();
  const [form, setForm] = useState(EMPTY_FORM);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState("");

  if (!auth.loading && auth.user) return <Navigate to="/sponsor/dashboard" replace />;

  function change(event) {
    setForm((current) => ({ ...current, [event.target.name]: event.target.value }));
  }

  async function submit(event) {
    event.preventDefault();
    setError("");
    if (form.password !== form.password_confirmation) {
      setError("Password confirmation does not match.");
      return;
    }
    setSubmitting(true);
    try {
      await auth.registerSponsor(form, false);
      navigate("/sponsor/dashboard", { replace: true });
    } catch (requestError) {
      const errors = requestError.response?.data?.errors;
      setError(errors ? Object.values(errors).flat().join(" ") : "Sponsor registration failed.");
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <main className="sponsor-registration-page">
      <form className="sponsor-registration-card" onSubmit={submit}>
        <div className="login-brand"><strong>BBDMS</strong><span>Blood Bank & Donor Management System</span></div>
        <div><h1>Register as a sponsor</h1><p>Create a synthetic person or organisation sponsor account.</p></div>
        {error && <div className="login-error" role="alert">{error}</div>}
        <div className="sponsor-registration-grid">
          <label>Sponsor type<select name="sponsor_type" value={form.sponsor_type} onChange={change}><option value="organisation">Organisation</option><option value="person">Person</option></select></label>
          {form.sponsor_type === "organisation" && <label>Organisation name<input name="organisation_name" value={form.organisation_name} onChange={change} required /></label>}
          <label>Contact person<input name="contact_person" value={form.contact_person} onChange={change} required /></label>
          <label>Synthetic phone<input name="phone" value={form.phone} onChange={change} required /></label>
          <label>Account display name<input name="full_name" value={form.full_name} onChange={change} required /></label>
          <label>Email<input name="email" type="email" value={form.email} onChange={change} autoComplete="username" required /></label>
          <label>Password<input name="password" type="password" minLength="8" value={form.password} onChange={change} autoComplete="new-password" required /></label>
          <label>Confirm password<input name="password_confirmation" type="password" minLength="8" value={form.password_confirmation} onChange={change} autoComplete="new-password" required /></label>
        </div>
        <p className="sponsor-registration-note">Use synthetic details only. Sponsor accounts have no institution and cannot access donor, inventory, or hospital-request records.</p>
        <button type="submit" disabled={submitting}>{submitting ? "Creating account…" : "Create sponsor account"}</button>
        <Link to="/login">Back to sign in</Link>
      </form>
    </main>
  );
}
