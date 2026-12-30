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
      .catch((requestError) =>
        setError(
          requestError.response?.status === 403
            ? "This account has no active sponsor details, so the sponsor pages cannot open. Register again as a sponsor, or ask the Admin."
            : "Sponsor dashboard data could not be loaded."
        )
      );
  }, []);

  if (error) return <div className="sponsor-page"><div className="sponsor-alert sponsor-alert--error">{error}</div></div>;
  if (!dashboard) return <div className="sponsor-page"><p>Loading sponsor dashboard…</p></div>;

  const summaryCards = [
    ["Camps supported", dashboard.summary.supported_camps, "Accepted or fulfilled offers"],
    ["Proposed offers", dashboard.summary.proposed_offers, "Waiting for camp-manager review"],
    ["Fulfilled offers", dashboard.summary.fulfilled_offers, "Recorded non-monetary support"],
  ];

  return (
    <div className="sponsor-page">
      <section className="sponsor-stats" aria-label="Sponsorship summary">
        {summaryCards.map(([label, value, description]) => (
          <article className="sponsor-stat" key={label}>
            <span>{label}</span>
            <strong>{value}</strong>
            <small>{description}</small>
          </article>
        ))}
      </section>

        <section className="sponsor-panel">
          <div className="sponsor-panel__heading">
            <h2>Upcoming supported camps</h2>
            <button className="sponsor-link-button" type="button" onClick={() => navigate("/dashboard/sponsor/my-sponsorships")}>View all</button>
          </div>
          <p className="sponsor-muted">{dashboard.summary.published_camps} published upcoming camp(s) are open for offers.</p>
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
    </div>
  );
}
