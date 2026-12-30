import { useState } from "react";
import FormField from "../../components/FormField";
import useLoader from "../../controllers/useLoader";
import { apiError, listMyCamps, listRegistrations } from "../../services/camp.service";
import "./camp-manager.css";

const STATUS_LABELS = { booked: "Booked", attended: "Attended", cancelled: "Cancelled", no_show: "No show" };
const showTime = (value) => (value ? value.replace("T", " ").slice(11, 16) : "");

/** FR-10: Camp manager > Registrations (donors who pre-registered). */
export default function RegistrationsPage() {
  const [campId, setCampId] = useState("");
  const [q, setQ] = useState("");

  const camps = useLoader(() => listMyCamps(), "reg-camps");
  const published = (camps.data || []).filter((c) => c.status === "published" || c.status === "completed");
  const options = published.map((c) => ({ value: String(c.id), label: `${c.name} · ${(c.startsAt || "").slice(0, 10)}` }));

  const regs = useLoader(
    () => (campId ? listRegistrations(campId) : Promise.resolve({ camp: null, rows: [] })),
    `reg-${campId}`
  );
  const needle = q.trim().toLowerCase();
  const list = (regs.data?.rows || []).filter(
    (r) => !needle || r.donorName.toLowerCase().includes(needle) || r.phone.includes(needle)
  );
  const camp = regs.data?.camp;
  const booked = list.filter((r) => r.status === "booked").length;

  return (
    <>
      <section className="camp-head">
        <h2>Camp registrations</h2>
        <p>Donors who pre-registered for your camp.</p>
      </section>

      <section className="camp-card">
        <div className="camp-grid">
          <FormField label="Camp" name="camp" as="select" options={options} placeholder="Choose a published camp"
            value={campId} onChange={(e) => setCampId(e.target.value)} />
          <FormField label="Search" name="q" type="search" placeholder="Donor name or phone"
            value={q} onChange={(e) => setQ(e.target.value)} />
        </div>
        {campId && (
          <p>
            <strong>{booked}</strong> booked{camp?.capacity ? ` · capacity ${camp.capacity}` : ""}
          </p>
        )}
      </section>

      <section className="camp-card">
        {regs.error && !regs.data && <p className="camp-empty">{apiError(regs.error).message}</p>}
        {!campId && <p className="camp-empty">Choose a published camp to see its registrations.</p>}
        {campId && regs.loading && !regs.data && <p className="camp-empty">Loading registrations…</p>}
        {campId && !regs.loading && !list.length && <p className="camp-empty">No registrations found.</p>}
        {list.length > 0 && (
         <div className="camp-table-wrap">
          <table className="camp-table">
            <thead>
              <tr>
                <th scope="col">Time</th>
                <th scope="col">Donor</th>
                <th scope="col">Group</th>
                <th scope="col">Phone</th>
                <th scope="col">Status</th>
              </tr>
            </thead>
            <tbody>
              {list.map((r) => (
                <tr key={r.id}>
                  <td>{showTime(r.scheduledAt)}</td>
                  <td>{r.donorName}</td>
                  <td>{r.bloodGroup}</td>
                  <td>{r.phone}</td>
                  <td><span className="camp-badge">{STATUS_LABELS[r.status] || r.status}</span></td>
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