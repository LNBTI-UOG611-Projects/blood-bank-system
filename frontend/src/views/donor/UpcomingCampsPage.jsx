import { useState } from "react";
import FormField from "../../components/FormField";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { apiError, cancelRegistration, listPublishedCamps, preRegister } from "../../services/donor.service";
import "./donor.css";

const DISTRICTS = ["Colombo", "Gampaha", "Kalutara", "Kandy", "Galle", "Kurunegala"];
const showTime = (value) => (value ? value.replace("T", " ").slice(0, 16) : "");

/** FR-10: Donor > Upcoming camps (view published camps, pre-register, cancel). */
export default function UpcomingCampsPage() {
  const toast = useToast();
  const [district, setDistrict] = useState("");
  const [q, setQ] = useState("");
  const [reload, setReload] = useState(0);

  const camps = useLoader(() => listPublishedCamps({ district, q }), `${district}|${q}|${reload}`);
  const list = camps.data || [];

  const handleRegister = async (camp) => {
    try {
      await preRegister(camp.id);
      toast.success("Registered", `You are pre-registered for ${camp.name}.`);
      setReload((n) => n + 1);
    } catch (err) {
      toast.error("Could not register", apiError(err).message);
    }
  };

  const handleCancel = async (camp) => {
    try {
      await cancelRegistration(camp.appointmentId);
      toast.success("Booking cancelled", `Your booking for ${camp.name} was cancelled.`);
      setReload((n) => n + 1);
    } catch (err) {
      toast.error("Could not cancel", apiError(err).message);
    }
  };

  return (
    <>
      <section className="donor-head">
        <h2>Upcoming camps</h2>
        <p>Find a donation camp near you and pre-register.</p>
      </section>

      <section className="donor-card">
        <div className="donor-filters">
          <FormField label="District" name="district" as="select" options={DISTRICTS} placeholder="All districts"
            value={district} onChange={(e) => setDistrict(e.target.value)} />
          <FormField label="Search" name="q" type="search" placeholder="Venue or camp name"
            value={q} onChange={(e) => setQ(e.target.value)} />
        </div>

        {camps.loading && !camps.data && <p className="donor-empty">Loading camps…</p>}
        {camps.error && !camps.data && <p className="donor-empty">{apiError(camps.error).message}</p>}
        {!camps.loading && camps.data && !list.length && <p className="donor-empty">No camps match your search.</p>}
        {list.length > 0 && (
         <div className="donor-table-wrap">
          <table className="donor-table">
            <thead>
              <tr>
                <th scope="col">Camp</th>
                <th scope="col">District</th>
                <th scope="col">Starts</th>
                <th scope="col">Capacity</th>
                <th scope="col"><span className="visually-hidden">Action</span></th>
              </tr>
            </thead>
            <tbody>
              {list.map((c) => (
                <tr key={c.id}>
                  <td><strong>{c.name}</strong><br /><span>{c.venue}</span></td>
                  <td>{c.district}</td>
                  <td>{showTime(c.startsAt)}</td>
                  <td>{c.capacity ?? "—"}</td>
                  <td>
                    {c.registered ? (
                      <>
                        <span className="donor-badge">{c.attended ? "Attended" : "Registered"}</span>{" "}
                        {c.appointmentId && (
                          <button type="button" className="btn btn--ghost btn--sm" onClick={() => handleCancel(c)}>
                            Cancel booking
                          </button>
                        )}
                      </>
                    ) : (
                      <button type="button" className="btn btn--primary btn--sm" onClick={() => handleRegister(c)}>
                        Pre-register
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