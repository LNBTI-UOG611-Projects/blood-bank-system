import { useEffect, useState } from "react";
import {
  getSponsorProfile,
  updateSponsorProfile,
} from "../../services/sponsor.service.js";
import "./sponsor.css";

export default function SponsorProfilePage() {
  const [profile, setProfile] = useState(null);
  const [form, setForm] = useState(null);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");

  useEffect(() => {
    getSponsorProfile()
      .then((data) => {
        setProfile(data);
        setForm({
          email: data.user.email,
          full_name: data.user.full_name,
          sponsor_type: data.sponsor.sponsor_type,
          organisation_name: data.sponsor.organisation_name || "",
          contact_person: data.sponsor.contact_person,
          phone: data.sponsor.phone,
        });
      })
      .catch(() => setError("Sponsor profile could not be loaded."));
  }, []);

  function change(event) {
    setForm((current) => ({ ...current, [event.target.name]: event.target.value }));
  }

  async function submit(event) {
    event.preventDefault();
    setSaving(true);
    setError("");
    setNotice("");
    try {
      const updated = await updateSponsorProfile(form);
      setProfile(updated);
      setNotice("Sponsor profile updated successfully.");
    } catch (requestError) {
      const errors = requestError.response?.data?.errors;
      setError(errors ? Object.values(errors).flat().join(" ") : "Profile changes could not be saved.");
    } finally {
      setSaving(false);
    }
  }

  return (
    <main className="sponsor-page">
      <header className="sponsor-page__header"><div><h1>Sponsor profile</h1><p>Your own synthetic contact and sponsor details.</p></div></header>
      {error && <div className="sponsor-alert sponsor-alert--error" role="alert">{error}</div>}
      {notice && <div className="sponsor-alert sponsor-alert--success" role="status">{notice}</div>}
      {!form || !profile ? <p>Loading sponsor profile…</p> : (
        <div className="sponsor-profile-layout">
          <section className="sponsor-panel">
            <h2>{form.sponsor_type === "organisation" ? "Organisation details" : "Personal sponsor details"}</h2>
            <form className="sponsor-form sponsor-profile-form" onSubmit={submit}>
              <label className="sponsor-field">Sponsor type
                <select name="sponsor_type" value={form.sponsor_type} onChange={change}>
                  <option value="organisation">Organisation</option>
                  <option value="person">Person</option>
                </select>
              </label>
              {form.sponsor_type === "organisation" && <label className="sponsor-field">Organisation name
                <input name="organisation_name" value={form.organisation_name} onChange={change} required />
              </label>}
              <label className="sponsor-field">Contact person
                <input name="contact_person" value={form.contact_person} onChange={change} required />
              </label>
              <label className="sponsor-field">Synthetic phone
                <input name="phone" value={form.phone} onChange={change} required />
              </label>
              <label className="sponsor-field">Account display name
                <input name="full_name" value={form.full_name} onChange={change} required />
              </label>
              <label className="sponsor-field">Email
                <input name="email" type="email" value={form.email} onChange={change} required />
              </label>
              <div className="sponsor-form__actions"><button className="sponsor-button sponsor-button--primary" type="submit" disabled={saving}>{saving ? "Saving…" : "Save changes"}</button></div>
            </form>
          </section>

          <aside className="sponsor-panel sponsor-account-card">
            <h2>Account</h2>
            <dl className="sponsor-details">
              <div><dt>Role</dt><dd>Sponsor</dd></div>
              <div><dt>Member since</dt><dd>{new Date(profile.sponsor.member_since).toLocaleDateString("en-GB", { month: "long", year: "numeric" })}</dd></div>
              <div><dt>Status</dt><dd><span className={`sponsor-account-status ${profile.sponsor.active ? "active" : "inactive"}`}>{profile.sponsor.active ? "Active" : "Inactive"}</span></dd></div>
            </dl>
            <p className="sponsor-muted">This profile is visible only where permitted for camp sponsorship coordination. No payment details are stored.</p>
          </aside>
        </div>
      )}
    </main>
  );
}
