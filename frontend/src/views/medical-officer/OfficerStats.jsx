import { useState } from "react";
import { Link } from "react-router-dom";
import { BloodGroupChip, Card, EmptyState, Skeleton, StatCard } from "../../components/ui";
import useLoader from "../../controllers/useLoader";
import { apiError } from "../../services/admin.service";
import { getOfficerDashboard } from "../../services/medicalOfficer.service";
import { formatDateTime } from "../../utils/format";
import { campDate } from "./format";
import "../bank-manager/bank-manager.css";
import "./medical-officer.css";

const BASE = "/dashboard/medical-officer";
const findDonors = (group) => `${BASE}/find-eligible-donors${group ? `?group=${encodeURIComponent(group)}` : ""}`;
// Blood groups are shown with a real minus sign, like BloodGroupChip
const pretty = (group) => group.replace("-", "−");

/**
 * Medical Officer In-Charge home (Figma "27 · Medical Officer · Dashboard"):
 * 4 numbers → low-stock alert with "Start call-up" → camps waiting for approval + low stock tiles.
 */
export default function OfficerStats() {
  const [reload, setReload] = useState(0);
  const { data, error, loading } = useLoader(getOfficerDashboard, `officer-dashboard-${reload}`);

  if (error && !data) {
    return <p className="alert alert--error" role="alert"><strong>Could not load the dashboard.</strong> {apiError(error).message}</p>;
  }
  if (!data) {
    return (
      <ul className="dash-stats dash-stats--4" aria-busy="true">
        {[1, 2, 3, 4].map((n) => (
          <li key={n} className="card" style={{ padding: "1.5rem" }}>
            <Skeleton width="50%" />
            <br />
            <Skeleton width="30%" height="1.75rem" />
          </li>
        ))}
      </ul>
    );
  }

  const { camps, donors, lowStock, callupsThisMonth } = data;
  const worst = lowStock?.[0];

  return (
    <>
      <div className="manager-freshness">
        <span>
          {data.bank.name} · numbers taken {formatDateTime(data.generatedAt)}
          {data.ruleSet ? ` · rule set v${data.ruleSet.version}` : ""}
        </span>
        <button type="button" className="btn btn--ghost btn--sm" onClick={() => setReload((n) => n + 1)} disabled={loading}>
          {loading && <span className="spinner" aria-hidden="true" />} Refresh
        </button>
      </div>
      {data.demoData && (
        <p className="alert alert--info demo-note" role="note">
          <strong>Synthetic demo data.</strong> Camps named "Demo camp" come from the demo seed. Real camps from the
          camp manager screens appear in the same places.
        </p>
      )}

      <ul className="dash-stats dash-stats--4">
        <li>
          <StatCard label="Camps to approve" value={camps.pending} note="Waiting for review" tone="amber"
            icon="check-circle" to={`${BASE}/approve-camps`} />
        </li>
        <li>
          <StatCard label="Low stock groups" value={lowStock ? lowStock.length : "—"} tone="red" icon="droplet"
            note={lowStock ? (lowStock.map((w) => pretty(w.blood_group)).join(" and ") || "All above the minimum") : "No active rule set"}
            to={findDonors(worst?.blood_group)} />
        </li>
        <li>
          <StatCard label="Call-ups this month" value={callupsThisMonth.campaigns} tone="teal" icon="mail"
            note={`${callupsThisMonth.replied} donors replied`} to={`${BASE}/call-up-campaigns`} />
        </li>
        <li>
          <StatCard label="Active donors" value={donors.contactable} note="Opted in to SMS" tone="blue"
            icon="user" to={`${BASE}/donor-records`} />
        </li>
      </ul>

      {!lowStock && (
        <p className="alert alert--warning" role="status">
          <strong>No active rule set.</strong> Stock warnings and call-up candidates are switched off (fail closed). Ask the Admin.
        </p>
      )}
      {worst && (
        <section className="officer-alert" aria-label="Low stock alert">
          <div>
            <h2 className="officer-alert__title">{pretty(worst.blood_group)} stock is below the minimum</h2>
            <p className="officer-alert__text">
              {worst.available} {worst.available === 1 ? "unit" : "units"} left (alert below {worst.threshold}).
              Start a call-up to reach eligible donors.
            </p>
          </div>
          <Link className="btn btn--primary" to={findDonors(worst.blood_group)}>Start call-up</Link>
        </section>
      )}

      <div className="officer-row">
        <Card title="Camps waiting for approval" icon="check-circle"
          action={camps.pending > camps.nextPending.length && (
            <Link to={`${BASE}/approve-camps`} className="text-link">See all {camps.pending}</Link>
          )}>
          {camps.nextPending.length ? (
            <div className="table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th scope="col">Venue</th>
                    <th scope="col">Date</th>
                    <th scope="col" className="num">Expected</th>
                    <th scope="col"><span className="visually-hidden">Action</span></th>
                  </tr>
                </thead>
                <tbody>
                  {camps.nextPending.map((c, i) => (
                    <tr key={c.id}>
                      <td className="cell-main">{c.venue}<span className="muted">{c.name}</span></td>
                      <td style={{ whiteSpace: "nowrap" }}>{campDate(c.startsAt)}</td>
                      <td className="num">{c.expectedDonors ?? "—"}</td>
                      <td className="num">
                        <Link className={`btn btn--sm ${i === 0 ? "btn--primary" : "btn--outline"}`}
                          to={`${BASE}/approve-camps?camp=${c.id}`} aria-label={`Review ${c.name}`}>
                          Review
                        </Link>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          ) : (
            <EmptyState icon="check-circle" title="Nothing to approve" text="New camp submissions will appear here." />
          )}
        </Card>

        <Card title="Low stock" icon="droplet">
          {lowStock?.length ? (
            <ul className="stock-tiles">
              {lowStock.map((w) => (
                <li key={w.blood_group} className="stock-tile">
                  <span className="stock-tile__head">
                    <BloodGroupChip group={w.blood_group} size="lg" />
                    <span className="badge badge--red">Low</span>
                  </span>
                  <span className="muted" title={`Alert below ${w.threshold}`}>{w.available} {w.available === 1 ? "unit" : "units"}</span>
                  <span className="stock-tile__bar" role="meter" aria-valuemin={0} aria-valuemax={w.threshold}
                    aria-valuenow={w.available} aria-label={`${pretty(w.blood_group)} stock`}>
                    <span style={{ width: `${Math.min(100, (w.available / Math.max(w.threshold, 1)) * 100)}%` }} />
                  </span>
                </li>
              ))}
            </ul>
          ) : (
            <EmptyState icon="check-circle" title={lowStock ? "Stock is healthy" : "Warnings are off"}
              text={lowStock ? "Every blood group is above its minimum." : "No active rule set."} />
          )}
          <Link className="btn btn--ghost btn--block officer-row__button" to={findDonors(worst?.blood_group)}>
            Find eligible donors
          </Link>
        </Card>
      </div>
    </>
  );
}
