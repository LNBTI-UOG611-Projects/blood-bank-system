import { useState } from "react";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { apiError, decideSponsorship, listSponsorships } from "../../services/camp.service";
import "./camp-manager.css";

const STATUS_LABELS = {
  proposed: "Offered", accepted: "Accepted", declined: "Declined", withdrawn: "Withdrawn", fulfilled: "Fulfilled",
};
const TYPE_LABELS = {
  publicity: "Publicity", refreshments: "Refreshments", venue: "Venue", transport: "Transport", other: "Other",
};

/** FR-11, FR-12: Camp manager > Sponsors (review support offers, no money). */
export default function SponsorsPage() {
  const toast = useToast();
  const [reload, setReload] = useState(0);
  const offers = useLoader(() => listSponsorships(), `offers-${reload}`);
  const list = offers.data || [];
  const open = list.filter((s) => s.status === "proposed");
  const decided = list.filter((s) => s.status !== "proposed");

  const decide = async (offer, decision) => {
    try {
      await decideSponsorship(offer.id, decision);
      toast.success(decision === "accepted" ? "Offer accepted" : "Offer declined", `${offer.sponsorName}'s offer was ${decision}.`);
      setReload((n) => n + 1);
    } catch (err) {
      toast.error("Could not save", apiError(err).message);
    }
  };

  return (
    <>
      <section className="camp-head">
        <h2>Camp sponsors</h2>
        <p>Review the support offered by sponsors (publicity, refreshments, venue, transport).</p>
      </section>

      <section className="camp-card">
        <h3>Offers waiting ({open.length})</h3>
        {offers.loading && !offers.data && <p className="camp-empty">Loading offers…</p>}
        {offers.error && !offers.data && <p className="camp-empty">{apiError(offers.error).message}</p>}
        {offers.data && !open.length && <p className="camp-empty">No offers waiting.</p>}
        {open.length > 0 && (
         <div className="camp-table-wrap">
          <table className="camp-table">
            <thead>
              <tr>
                <th scope="col">Sponsor</th>
                <th scope="col">Camp</th>
                <th scope="col">Support</th>
                <th scope="col">Quantity</th>
                <th scope="col">Delivery</th>
                <th scope="col"><span className="visually-hidden">Actions</span></th>
              </tr>
            </thead>
            <tbody>
              {open.map((s) => (
                <tr key={s.id}>
                  <td><strong>{s.sponsorName}</strong><br /><span>{s.description}</span></td>
                  <td>{s.campName}</td>
                  <td>{TYPE_LABELS[s.supportType] || s.supportType}</td>
                  <td>{s.quantityDetail || "—"}</td>
                  <td>{s.deliveryDate || "—"}</td>
                  <td>
                    <button type="button" className="btn btn--primary btn--sm" onClick={() => decide(s, "accepted")}>Accept</button>{" "}
                    <button type="button" className="btn btn--ghost btn--sm" onClick={() => decide(s, "declined")}>Decline</button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
         </div>
        )}
      </section>

      <section className="camp-card">
        <h3>Decided offers ({decided.length})</h3>
        {offers.data && !decided.length && <p className="camp-empty">Nothing decided yet.</p>}
        {decided.length > 0 && (
         <div className="camp-table-wrap">
          <table className="camp-table">
            <thead>
              <tr>
                <th scope="col">Sponsor</th>
                <th scope="col">Camp</th>
                <th scope="col">Support</th>
                <th scope="col">Status</th>
              </tr>
            </thead>
            <tbody>
              {decided.map((s) => (
                <tr key={s.id}>
                  <td>{s.sponsorName}</td>
                  <td>{s.campName}</td>
                  <td>{TYPE_LABELS[s.supportType] || s.supportType}</td>
                  <td><span className="camp-badge">{STATUS_LABELS[s.status] || s.status}</span></td>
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