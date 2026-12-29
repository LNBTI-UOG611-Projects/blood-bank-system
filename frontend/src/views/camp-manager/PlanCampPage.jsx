import { useState } from "react";
import FormField from "../../components/FormField";
import useAuth from "../../controllers/useAuth";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { apiError, createDraft, listMyCamps, submitForApproval, validateCamp } from "../../services/camp.service";
import "./camp-manager.css";

const DISTRICTS = ["Colombo", "Gampaha", "Kalutara", "Kandy", "Galle", "Kurunegala"];

const STATUS_LABELS = {
  draft: "Draft",
  pending_approval: "Pending approval",
  published: "Approved",
  completed: "Completed",
  cancelled: "Cancelled",
};

const EMPTY = {
  name: "", venue: "", district: "", startsAt: "", endsAt: "",
  expectedDonors: "", organiserName: "", organiserPhone: "",
};

const showTime = (value) => (value ? value.replace("T", " ").slice(0, 16) : "");

/** FR-08, FR-09: Camp manager > Plan camp (draft, then submit for approval). */
export default function PlanCampPage() {
  const { user } = useAuth();
  const toast = useToast();
  const [values, setValues] = useState(EMPTY);
  const [errors, setErrors] = useState({});
  const [busy, setBusy] = useState(false);
  const [reload, setReload] = useState(0);

  const camps = useLoader(() => listMyCamps(), `camps-${reload}`);
  const list = camps.data || [];

  const setField = (field) => (e) => setValues((v) => ({ ...v, [field]: e.target.value }));

  // Saves the draft. Returns the new camp, or null if the form has errors.
  const saveDraft = async () => {
    const found = validateCamp(values);
    setErrors(found);
    if (Object.keys(found).length) return null;
    return createDraft(values);
  };

  const handleSaveDraft = async (e) => {
    e.preventDefault();
    setBusy(true);
    try {
      const camp = await saveDraft();
      if (camp) {
        toast.success("Draft saved", `${camp.name} was saved as a draft.`);
        setValues(EMPTY);
        setReload((n) => n + 1);
      }
    } catch (err) {
     toast.error("Could not save", apiError(err).message);
    } finally {
      setBusy(false);
    }
  };

  const handleSubmitNew = async () => {
    setBusy(true);
    try {
      const camp = await saveDraft();
      if (camp) {
        await submitForApproval(camp.id);
        toast.success("Sent for approval", `${camp.name} was sent to the Medical Officer.`);
        setValues(EMPTY);
        setReload((n) => n + 1);
      }
    } catch (err) {
      toast.error("Could not submit", apiError(err).message);
    } finally {
      setBusy(false);
    }
  };

  const handleSubmitDraft = async (camp) => {
    try {
      await submitForApproval(camp.id);
      toast.success("Sent for approval", `${camp.name} was sent to the Medical Officer.`);
      setReload((n) => n + 1);
    } catch (err) {
      toast.error("Could not submit", apiError(err).message);
    }
  };

  return (
    <>
      <section className="camp-head">
        <h2>Plan a donation camp</h2>
        <p>New camps are sent to the Medical Officer for approval.</p>
      </section>

      <form className="camp-card" onSubmit={handleSaveDraft} noValidate>
        <div className="camp-grid">
          <FormField label="Organising blood bank" name="bloodBank" value={user?.institution?.name || ""} readOnly />
          <FormField label="Camp name *" name="name" value={values.name} onChange={setField("name")} error={errors.name} />
          <FormField label="Venue *" name="venue" value={values.venue} onChange={setField("venue")} error={errors.venue} />
          <FormField label="District *" name="district" as="select" options={DISTRICTS} placeholder="Choose a district"
            value={values.district} onChange={setField("district")} error={errors.district} />
          <FormField label="Starts at *" name="startsAt" type="datetime-local"
            value={values.startsAt} onChange={setField("startsAt")} error={errors.startsAt} />
          <FormField label="Ends at *" name="endsAt" type="datetime-local"
            value={values.endsAt} onChange={setField("endsAt")} error={errors.endsAt} />
          <FormField label="Expected donors" name="expectedDonors" type="number" min="0"
            value={values.expectedDonors} onChange={setField("expectedDonors")} error={errors.expectedDonors} />
          <FormField label="Organiser name" name="organiserName" value={values.organiserName} onChange={setField("organiserName")} />
          <FormField label="Organiser phone (synthetic)" name="organiserPhone" value={values.organiserPhone} onChange={setField("organiserPhone")} />
        </div>

        <div className="camp-actions">
          <button type="submit" className="btn btn--ghost" disabled={busy}>Save draft</button>
          <button type="button" className="btn btn--primary" disabled={busy} onClick={handleSubmitNew}>
            Submit for approval
          </button>
        </div>
      </form>

      <section className="camp-card">
        <h3>My camps</h3>
        {camps.loading && !camps.data && <p className="camp-empty">Loading camps…</p>}
        {!camps.loading && !list.length && <p className="camp-empty">No camps yet. Plan your first camp above.</p>}
        {list.length > 0 && (
         <div className="camp-table-wrap">
          <table className="camp-table">
            <thead>
              <tr>
                <th scope="col">Camp</th>
                <th scope="col">District</th>
                <th scope="col">Starts</th>
                <th scope="col">Status</th>
                <th scope="col"><span className="visually-hidden">Actions</span></th>
              </tr>
            </thead>
            <tbody>
              {list.map((c) => (
                <tr key={c.id}>
                  <td><strong>{c.name}</strong><br /><span>{c.venue}</span></td>
                  <td>{c.district}</td>
                  <td>{showTime(c.startsAt)}</td>
                  <td>
                    <span className={`camp-badge camp-badge--${c.status}`}>{STATUS_LABELS[c.status] || c.status}</span>
                  </td>
                  <td>
                    {c.status === "draft" && (
                      <button type="button" className="btn btn--ghost btn--sm" onClick={() => handleSubmitDraft(c)}>
                        Submit for approval
                      </button>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
         </div>
        )}
      </section>
    </>
  );
}