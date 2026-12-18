import { useState } from "react";
import { Link } from "react-router-dom";
import { BarChart, BloodGroupChip, Card, DonutChart, EmptyState, Skeleton, StatCard } from "../../components/ui";
import useLoader from "../../controllers/useLoader";
import { getManagerDashboard } from "../../services/bankManager.service";
import { apiError } from "../../services/admin.service";
import { COMPONENTS, UNIT_STATUSES } from "../../utils/schema";
import { formatDateTime } from "../../utils/format";
import DemoDataNote from "./DemoDataNote";
import { formatMinutes, timeUntil } from "./format";
import "./bank-manager.css";

const BASE = "/dashboard/manager";
const DAY = new Intl.DateTimeFormat("en-GB", { weekday: "short", day: "numeric" });

/** Blood Bank Manager home (FR-18, FR-41): stock, warnings, queue and reservations of the OWN bank. */
export default function ManagerStats() {
  const [reload, setReload] = useState(0);
  const { data, error, loading } = useLoader(getManagerDashboard, `manager-dashboard-${reload}`);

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

  const { stock, warnings, requests, reservations } = data;
  const lowGroups = (warnings.lowStock || []).map((w) => w.blood_group);
  const statusData = Object.entries(data.unitsByStatus)
    .filter(([status]) => !["issued", "discarded", "expired"].includes(status))
    .map(([status, value]) => ({ label: UNIT_STATUSES[status]?.label || status, value, tone: UNIT_STATUSES[status]?.tone }));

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
      <DemoDataNote show={data.demoData} />

      <ul className="dash-stats dash-stats--4">
        <li>
          <StatCard label="Available units" value={stock.totalAvailable} note="Screened and not expired"
            tone="teal" icon="droplet" to={`${BASE}/inventory`} />
        </li>
        <li>
          <StatCard label="Requests in queue" value={requests.inQueue}
            note={`${requests.high} high priority · oldest ${formatMinutes(requests.oldestWaitingMinutes)}`}
            tone="amber" icon="activity" to={`${BASE}/hospital-requests`} />
        </li>
        <li>
          <StatCard label="Active reservations" value={reservations.active}
            note={`${reservations.endingSoon} end within 10 min`} tone="blue" icon="lock" to={`${BASE}/reservations`} />
        </li>
        <li>
          <StatCard label="Expiring soon" value={warnings.expiringCount}
            note={warnings.expiryWarningDays ? `Within ${warnings.expiryWarningDays} days` : "No active rule set"}
            tone="red" icon="alert-circle" to={`${BASE}/inventory?expiring=1`} />
        </li>
      </ul>

      <div className="dash-grid">
        <Card title="Alerts" icon="alert-circle">
          {!data.ruleSet ? (
            <p className="alert alert--warning">
              No active rule set, so low-stock and expiry warnings are switched off (fail closed). Ask the Admin to activate one.
            </p>
          ) : (
            <ul className="alert-list">
              {warnings.lowStock.map((w) => (
                <li key={w.blood_group} className="alert-list__item alert-list__item--amber">
                  <BloodGroupChip group={w.blood_group} />
                  <span><strong>Low stock</strong> · {w.available} available, alert below {w.threshold}</span>
                </li>
              ))}
              {warnings.expiringUnits.map((u) => (
                <li key={u.id} className="alert-list__item alert-list__item--red">
                  <BloodGroupChip group={u.bloodGroup} />
                  <span><strong>{u.unitCode}</strong> · {COMPONENTS[u.componentType]} · expires {timeUntil(u.expiresAt)}</span>
                </li>
              ))}
              {requests.cancellationRequested > 0 && (
                <li className="alert-list__item alert-list__item--purple">
                  <span className="alert-list__icon" aria-hidden="true">!</span>
                  <span>
                    <strong>{requests.cancellationRequested} cancellation request(s)</strong> waiting ·{" "}
                    <Link className="text-link" to={`${BASE}/reservations`}>release reservations</Link>
                  </span>
                </li>
              )}
              {!warnings.lowStock.length && !warnings.expiringUnits.length && !requests.cancellationRequested && (
                <li><EmptyState icon="check-circle" title="No alerts" text="Stock is above every threshold and nothing expires soon." /></li>
              )}
            </ul>
          )}
        </Card>

        <Card title="Available by blood group" icon="droplet"
          action={<Link to={`${BASE}/inventory`} className="text-link">Inventory</Link>}>
          <BarChart label="Available units by blood group"
            data={Object.entries(stock.byGroup).map(([group, value]) => ({ label: group, value, tone: lowGroups.includes(group) ? "amber" : "red" }))} />
        </Card>

        <Card title="Donations in the last 7 days" icon="heart">
          <BarChart label="Donations per day"
            data={data.donationsLast7Days.map((d) => ({ label: DAY.format(new Date(`${d.date}T12:00:00+05:30`)), value: d.count, tone: "teal" }))} />
        </Card>

        <Card title="Units by status" icon="activity">
          <DonutChart data={statusData} caption="units" />
        </Card>
      </div>
    </>
  );
}
