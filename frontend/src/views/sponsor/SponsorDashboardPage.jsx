import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import SponsorStatusBadge from "../../components/sponsor/SponsorStatusBadge.jsx";
import { getSponsorDashboard } from "../../services/sponsor.service.js";
import "./sponsor.css";

const dateFormatter = new Intl.DateTimeFormat("en-GB", {
  dateStyle: "medium",
  timeZone: "Asia/Colombo",
});

export default function SponsorDashboardPage() {
  const navigate = useNavigate();
  const [dashboard, setDashboard] = useState(null);
  const [error, setError] = useState("");

  useEffect(() => {
    getSponsorDashboard()
      .then(setDashboard)
      .catch(() => setError("Sponsor dashboard data could not be loaded."));
  }, []);

  if (error) return <main className="sponsor-page"><div className="sponsor-alert sponsor-alert--error">{error}</div></main>;
  if (!dashboard) return <main className="sponsor-page"><p>Loading sponsor dashboard…</p></main>;

  const summaryCards = [
    ["Camps supported", dashboard.summary.supported_camps, "Accepted or fulfilled offers"],
    ["Proposed offers", dashboard.summary.proposed_offers, "Waiting for camp-manager review"],
    ["Fulfilled offers", dashboard.summary.fulfilled_offers, "Recorded non-monetary support"],
  ];

  return (
    <main className="sponsor-page">
      <header className="sponsor-page__header">
        <div>
          <h1>Sponsor dashboard</h1>
          <p>Your camp support activity · synthetic prototype data</p>
        </div>
      </header>

      <section className="sponsor-stats" aria-label="Sponsorship summary">
        {summaryCards.map(([label, value, description]) => (
          <article className="sponsor-stat" key={label}>
            <span>{label}</span>
            <strong>{value}</strong>
            <small>{description}</small>
          </article>
        ))}
      </section>

      <div className="sponsor-dashboard-grid">
        <section className="sponsor-panel">
          <div className="sponsor-panel__heading">
            <h2>Upcoming supported camps</h2>
            <button className="sponsor-link-button" type="button" onClick={() => navigate("/sponsor/offers")}>View all</button>
          </div>
          {dashboard.upcoming_offers.length === 0 ? (
            <p className="sponsor-empty">You have no upcoming active offers.</p>
          ) : (
            <div className="sponsor-table-wrap">
              <table className="sponsor-table">
                <thead><tr><th>Camp</th><th>Date</th><th>Support</th><th>Status</th></tr></thead>
                <tbody>{dashboard.upcoming_offers.map((offer) => (
                  <tr key={offer.id}>
                    <td><strong>{offer.camp.name}</strong><small>{offer.camp.venue}</small></td>
                    <td>{dateFormatter.format(new Date(offer.camp.starts_at))}</td>
                    <td className="sponsor-capitalize">{offer.support_type}</td>
                    <td><SponsorStatusBadge status={offer.status} /></td>
                  </tr>
                ))}</tbody>
              </table>
            </div>
          )}
        </section>

        <aside className="sponsor-panel sponsor-quick-actions">
          <h2>Quick actions</h2>
          <button className="sponsor-button sponsor-button--primary" type="button" onClick={() => navigate("/sponsor/offer")}>Offer sponsorship</button>
          <button className="sponsor-button sponsor-button--secondary" type="button" onClick={() => navigate("/sponsor/camps")}>Find camps to support</button>
          <button className="sponsor-button sponsor-button--secondary" type="button" onClick={() => navigate("/sponsor/offers")}>View my sponsorships</button>
          <p className="sponsor-muted">{dashboard.summary.published_camps} published upcoming camp(s) are visible.</p>
        </aside>
      </div>
    </main>
  );
}
