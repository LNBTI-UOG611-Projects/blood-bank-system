import { useEffect, useMemo, useState } from "react";
import { useNavigate } from "react-router-dom";
import SponsorStatusBadge from "../../components/sponsor/SponsorStatusBadge.jsx";
import {
  getSponsorOffer,
  listSponsorOffers,
  withdrawSponsorOffer,
} from "../../services/sponsor.service.js";
import "./sponsor.css";

const FILTERS = ["all", "proposed", "accepted", "fulfilled", "declined", "withdrawn"];
const dateFormatter = new Intl.DateTimeFormat("en-GB", { dateStyle: "medium", timeZone: "Asia/Colombo" });
const dateTimeFormatter = new Intl.DateTimeFormat("en-GB", { dateStyle: "medium", timeStyle: "short", timeZone: "Asia/Colombo" });

export default function MySponsorshipsPage() {
  const navigate = useNavigate();
  const [offers, setOffers] = useState([]);
  const [filter, setFilter] = useState("all");
  const [selected, setSelected] = useState(null);
  const [withdrawReason, setWithdrawReason] = useState("");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");

  useEffect(() => {
    listSponsorOffers()
      .then(setOffers)
      .catch(() => setError("Your sponsorship offers could not be loaded."))
      .finally(() => setLoading(false));
  }, []);

  const counts = useMemo(() => offers.reduce((result, offer) => {
    result[offer.status] = (result[offer.status] || 0) + 1;
    return result;
  }, {}), [offers]);
  const visibleOffers = filter === "all" ? offers : offers.filter((offer) => offer.status === filter);

  async function openDetails(id) {
    setError("");
    try { setSelected(await getSponsorOffer(id)); }
    catch { setError("Offer details could not be loaded."); }
  }

  async function withdraw() {
    if (!selected || !withdrawReason.trim()) return;
    setError("");
    try {
      const updated = await withdrawSponsorOffer(selected.id, withdrawReason.trim());
      setOffers((current) => current.map((offer) => offer.id === updated.id ? updated : offer));
      setSelected(updated);
      setWithdrawReason("");
      setNotice("The proposed offer was withdrawn and its history was preserved.");
    } catch (requestError) {
      setError(requestError.response?.data?.error || "The offer could not be withdrawn.");
    }
  }

  return (
    <div className="sponsor-page">
      <header className="sponsor-page__header">
        <div><p>Every offer you have made and its current status.</p></div>
        <button className="sponsor-button sponsor-button--primary" type="button" onClick={() => navigate("/dashboard/sponsor/offer-sponsorship")}>New offer</button>
      </header>
      {error && <div className="sponsor-alert sponsor-alert--error" role="alert">{error}</div>}
      {notice && <div className="sponsor-alert sponsor-alert--success" role="status">{notice}</div>}

      <div className="sponsor-tabs" aria-label="Filter sponsorships">
        {FILTERS.map((status) => (
          <button key={status} type="button" className={filter === status ? "active" : ""} onClick={() => setFilter(status)}>
            {status === "all" ? `All (${offers.length})` : `${status} (${counts[status] || 0})`}
          </button>
        ))}
      </div>

      {loading ? <p>Loading your sponsorships…</p> : (
        <div className="sponsor-offers-layout">
          <section className="sponsor-panel">
            <div className="sponsor-table-wrap">
              <table className="sponsor-table">
                <thead><tr><th>Camp</th><th>Date</th><th>Support</th><th>Quantity/delivery</th><th>Status</th><th>Action</th></tr></thead>
                <tbody>{visibleOffers.map((offer) => (
                  <tr key={offer.id}>
                    <td><strong>{offer.camp.name}</strong><small>{offer.camp.venue}</small></td>
                    <td>{dateFormatter.format(new Date(offer.camp.starts_at))}</td>
                    <td className="sponsor-capitalize">{offer.support_type}</td>
                    <td>{offer.quantity_detail || "—"}</td>
                    <td><SponsorStatusBadge status={offer.status} /></td>
                    <td><button className="sponsor-link-button" type="button" onClick={() => openDetails(offer.id)}>Details</button></td>
                  </tr>
                ))}</tbody>
              </table>
            </div>
            {visibleOffers.length === 0 && <p className="sponsor-empty">No offers match this status.</p>}
          </section>

          {selected && (
            <aside className="sponsor-panel sponsor-offer-detail">
              <div className="sponsor-panel__heading"><h2>Offer details</h2><button className="sponsor-link-button" type="button" onClick={() => setSelected(null)}>Close</button></div>
              <SponsorStatusBadge status={selected.status} />
              <h3>{selected.camp.name}</h3>
              <p>{selected.description}</p>
              <dl className="sponsor-details">
                <div><dt>Support type</dt><dd className="sponsor-capitalize">{selected.support_type}</dd></div>
                <div><dt>Quantity/detail</dt><dd>{selected.quantity_detail || "Not specified"}</dd></div>
                <div><dt>Delivery date</dt><dd>{selected.delivery_date ? dateFormatter.format(new Date(`${selected.delivery_date}T00:00:00`)) : "Not specified"}</dd></div>
              </dl>
              {selected.status === "proposed" && <div className="sponsor-offer-actions">
                <button className="sponsor-button sponsor-button--secondary" type="button" onClick={() => navigate(`/dashboard/sponsor/offer-sponsorship?edit=${selected.id}`)}>Edit offer</button>
                <label className="sponsor-field">Reason for withdrawal
                  <textarea rows="2" value={withdrawReason} onChange={(event) => setWithdrawReason(event.target.value)} />
                </label>
                <button className="sponsor-button sponsor-button--primary" type="button" disabled={!withdrawReason.trim()} onClick={withdraw}>Withdraw proposed offer</button>
              </div>}
              <h3>Status history</h3>
              <ol className="sponsor-history">
                {(selected.status_history || []).map((event, index) => (
                  <li key={`${event.action}-${event.occurred_at}-${index}`}>
                    <strong>{event.status || event.action}</strong>
                    <span>{dateTimeFormatter.format(new Date(event.occurred_at))}</span>
                    {event.reason && <small>{event.reason}</small>}
                  </li>
                ))}
              </ol>
            </aside>
          )}
        </div>
      )}
    </div>
  );
}
