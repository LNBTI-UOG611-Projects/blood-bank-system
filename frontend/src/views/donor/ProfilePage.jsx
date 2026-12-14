import { useState } from "react";
import FormField from "../../components/FormField";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { apiError, completeProfile, getProfile, updateProfile } from "../../services/donor.service";
import "./donor.css";

const DISTRICTS = ["Colombo", "Gampaha", "Kalutara", "Kandy", "Galle", "Kurunegala"];
const GROUPS = ["A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"];
const SEXES = [{ value: "female", label: "Female" }, { value: "male", label: "Male" }];
const EMPTY = { fullName: "", dateOfBirth: "", sex: "", bloodGroup: "", phone: "", district: "" };

/** FR-05: Donor > Profile ("Complete your donor profile", then edit). */
export default function ProfilePage() {
  const toast = useToast();
  const [reload, setReload] = useState(0);
  const [form, setForm] = useState(null); // null = use the saved profile
  const [consent, setConsent] = useState(true);
  const [errors, setErrors] = useState({});
  const [busy, setBusy] = useState(false);

  const result = useLoader(() => getProfile(), `profile-${reload}`);
  const loaded = result.data !== undefined && !result.loading;
  const profile = result.data;
  const values = form || (profile ? { ...EMPTY, ...profile, bloodGroup: profile.bloodGroup || "" } : EMPTY);
  const set = (f) => (e) => setForm({ ...values, [f]: e.target.value });

  const handleSubmit = async (e) => {
    e.preventDefault();
    setBusy(true);
    setErrors({});
    try {
      if (profile) await updateProfile(values);
      else await completeProfile(values, consent);
      toast.success("Profile saved", "Your donor details were saved.");
      setForm(null);
      setReload((n) => n + 1);
    } catch (err) {
      const { message, fields } = apiError(err);
      setErrors({ ...fields, dateOfBirth: fields.date_of_birth, fullName: fields.full_name, bloodGroup: fields.blood_group });
      toast.error("Could not save", message);
    } finally {
      setBusy(false);
    }
  };

  return (
    <>
      <section className="donor-head">
        <h2>{profile ? "My profile" : "Complete your donor profile"}</h2>
        <p>{profile ? "Keep your details up to date." : "Add your details so you can pre-register for camps."}</p>
      </section>

      <form className="donor-card" onSubmit={handleSubmit} noValidate>
        {result.loading && !result.data && <p className="donor-empty">Loading…</p>}
        {loaded && (
          <>
            <div className="donor-filters">
              <FormField label="Full name *" name="fullName" value={values.fullName} onChange={set("fullName")} error={errors.fullName} />
              <FormField label="Date of birth *" name="dateOfBirth" type="date" value={values.dateOfBirth || ""} onChange={set("dateOfBirth")} error={errors.dateOfBirth} />
              <FormField label="Sex *" name="sex" as="select" options={SEXES} placeholder="Choose" value={values.sex} onChange={set("sex")} error={errors.sex} />
              <FormField label="Blood group" name="bloodGroup" as="select" options={GROUPS} placeholder="Not known" value={values.bloodGroup} onChange={set("bloodGroup")} error={errors.bloodGroup} />
              <FormField label="Mobile number (synthetic) *" name="phone" value={values.phone} onChange={set("phone")} error={errors.phone} />
              <FormField label="District *" name="district" as="select" options={DISTRICTS} placeholder="Choose a district" value={values.district} onChange={set("district")} error={errors.district} />
            </div>
            {!profile && (
              <label>
                <input type="checkbox" checked={consent} onChange={(e) => setConsent(e.target.checked)} />{" "}
                Send me SMS alerts about camps and urgent call-ups
              </label>
            )}
            <div className="camp-actions">
              <button type="submit" className="btn btn--primary" disabled={busy}>
                {profile ? "Save changes" : "Save my profile"}
              </button>
            </div>
          </>
        )}
      </form>
    </>
  );
}