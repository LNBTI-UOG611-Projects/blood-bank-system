import { useEffect, useState } from "react";
import { getTechnicianDashboard } from "../../services/technician.service.js";
import "./technician.css";

export default function TechnicianDashboardPage() {
  const [dashboard, setDashboard] = useState(null); const [error, setError] = useState("");
  useEffect(() => { getTechnicianDashboard().then(setDashboard).catch(() => setError("Dashboard data could not be loaded.")); }, []);
  if (error) return <main className="tech-page"><div className="tech-error">{error}</div></main>;
  if (!dashboard) return <main className="tech-page"><p>Loading technician dashboard…</p></main>;
  const cards = [["Available units", dashboard.counts.available], ["Pending screening", dashboard.counts.pending_screening], ["Expiring in 7 days", dashboard.counts.expiring_in_7_days], ["Active requests", dashboard.counts.active_requests]];
  return <main className="tech-page"><header className="tech-page__header"><div><h1>Technician dashboard</h1><p>{dashboard.blood_bank.name} · synthetic prototype operations</p></div></header><section className="tech-grid" aria-label="Operational summary">{cards.map(([label, value]) => <article className="tech-card" key={label}><span>{label}</span><strong>{value}</strong></article>)}</section><section className="tech-panel"><h2>Request queue</h2>{dashboard.request_queue.length === 0 ? <p className="tech-muted">No active requests.</p> : <table className="tech-table"><thead><tr><th>Request</th><th>Hospital</th><th>Group/component</th><th>Remaining</th><th>Urgency</th><th>Status</th></tr></thead><tbody>{dashboard.request_queue.map((request) => <tr key={request.id}><td>REQ-{request.id}</td><td>{request.hospital.name}</td><td>{request.blood_group} · {request.component_type}</td><td>{request.quantity_remaining}</td><td>{request.urgency}</td><td><span className="tech-status">{request.status}</span></td></tr>)}</tbody></table>}</section><section className="tech-panel"><h2>Awaiting second-technician confirmation</h2><p>{dashboard.counts.awaiting_issue_confirmation} issue(s) waiting for a different technician.</p></section></main>;
}
