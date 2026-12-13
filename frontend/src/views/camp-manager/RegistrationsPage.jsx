import { useState } from "react";
import FormField from "../../components/FormField";
import useLoader from "../../controllers/useLoader";
import { REGISTRATION_CAMPS, listRegistrations } from "../../services/camp.service";
import "./camp-manager.css";

const STATUS_LABELS = { booked: "Booked", attended: "Attended", cancelled: "Cancelled", no_show: "No show" };
const CAMP_OPTIONS = REGISTRATION_CAMPS.map((c) => ({ value: String(c.id), label: `${c.name} · ${c.startsAt.slice(0, 10)}` }));
const showTime = (value) => (value ? value.replace("T", " ").slice(11, 16) : "");

/** FR-10: Camp manager > Registrations (donors who pre-registered). */
export default function RegistrationsPage() {
  const [campId, setCampId] = useState(String(REGISTRATION_CAMPS[0].id));
  const [q, setQ] = useState("");

  const regs = useLoader(() => listRegistrations(campId, q), `${campId}|${q}`);
  const list = regs.data || [];
  const camp = REGISTRATION_CAMPS.find((c) => String(c.id) === campId);
  const booked = list.filter((r) => r.status === "booked").length;

  return (
    <>
      <section className="camp-head">
        <h2>Camp registrations</h2>
        <p>Donors who pre-registered for your camp.</p>
      </section>

      <section className="camp-card">
        <div className="camp-grid">
          <FormField label="Camp" name="camp" as="select" options={CAMP_OPTIONS} placeholder="Choose a camp"
            value={campId} onChange={(e) => setCampId(e.target.value)} />
          <FormField label="Search" name="q" type="search" placeholder="Donor name or phone"
            value={q} onChange={(e) => setQ(e.target.value)} />
        </div>
        <p>
          <strong>{booked}</strong> booked{camp ? ` · capacity ${camp.capacity}` : ""}
        </p>
      </section>

      <section className="camp-card">
        {regs.loading && !regs.data && <p className="camp-empty">Loading registrations…</p>}
        {!regs.loading && !list.length && <p className="camp-empty">No registrations found.</p>}
        {list.length > 0 && (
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
        )}
      </section>
    </>
  );
}