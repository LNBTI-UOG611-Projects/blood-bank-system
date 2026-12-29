import { useState } from "react";
import FormField from "../../components/FormField";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { apiError, listOutcomeCamps, saveOutcome } from "../../services/camp.service";
import "./camp-manager.css";

const showDate = (value) => (value ? value.slice(0, 10) : "—");

/** Camp manager > Camp outcomes (record attended_count, complete the camp). */
export default function CampOutcomesPage() {
  const toast = useToast();
  const [reload, setReload] = useState(0);
  const [campId, setCampId] = useState("");
  const [attended, setAttended] = useState("");
  const [busy, setBusy] = useState(false);

  const camps = useLoader(() => listOutcomeCamps(), `outcome-${reload}`);
  const list = camps.data || [];
  const open = list.filter((c) => c.status === "published");
  const done = list.filter((c) => c.status === "completed");
  const selected = list.find((c) => String(c.id) === campId);
  const options = open.map((c) => ({ value: String(c.id), label: `${c.name} · ${showDate(c.startsAt)}` }));

  const handleSave = async (e) => {
    e.preventDefault();
    setBusy(true);
    try {
      await saveOutcome(campId, attended);
      toast.success("Outcome saved", "The camp was marked as completed.");
      setCampId("");
      setAttended("");
      setReload((n) => n + 1);
    } catch (err) {
      toast.error("Could not save", apiError(err).message);
    } finally {
      setBusy(false);
    }
  };

  return (
    <>
      <section className="camp-head">
        <h2>Record camp outcome</h2>
        <p>What happened on the day.</p>
      </section>

      <form className="camp-card" onSubmit={handleSave} noValidate>
        <div className="camp-grid">
          <FormField label="Camp *" name="camp" as="select" options={options} placeholder="Choose a camp"
            value={campId} onChange={(e) => setCampId(e.target.value)} />
          <FormField label="Donors attended *" name="attended" type="number" min="0"
            value={attended} onChange={(e) => setAttended(e.target.value)} />
        </div>
        {selected && (
          <p>
            From donation records: <strong>{selected.collected}</strong> collected · <strong>{selected.deferred}</strong> deferred
          </p>
        )}
        <div className="camp-actions">
          <button type="submit" className="btn btn--primary" disabled={busy || !campId}>Save outcome</button>
        </div>
      </form>

      <section className="camp-card">
        <h3>Past camps</h3>
        {camps.error && !camps.data && <p className="camp-empty">{apiError(camps.error).message}</p>}
        {camps.loading && !camps.data && <p className="camp-empty">Loading…</p>}
        {!camps.loading && camps.data && !done.length && <p className="camp-empty">No completed camps yet.</p>}
        {done.length > 0 && (
         <div className="camp-table-wrap">
          <table className="camp-table">
            <thead>
              <tr>
                <th scope="col">Camp</th>
                <th scope="col">Date</th>
                <th scope="col">Attended</th>
                <th scope="col">Collected</th>
                <th scope="col">Deferred</th>
              </tr>
            </thead>
            <tbody>
              {done.map((c) => (
                <tr key={c.id}>
                  <td>{c.name}</td>
                  <td>{showDate(c.startsAt)}</td>
                  <td>{c.attendedCount}</td>
                  <td>{c.collected}</td>
                  <td>{c.deferred}</td>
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