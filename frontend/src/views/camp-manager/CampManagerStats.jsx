import { Link } from "react-router-dom";
import { EmptyState, Skeleton, StatCard } from "../../components/ui";
import useAutoRefresh from "../../controllers/useAutoRefresh";
import useLoader from "../../controllers/useLoader";
import { apiError, getCampManagerDashboard } from "../../services/camp.service";

const BASE = "/dashboard/camp-manager";
const showTime = (v) => (v ? v.replace("T", " ").slice(0, 16) : "");

/** Camp manager home: real numbers for this blood bank's camps. */
export default function CampManagerStats() {
  const tick = useAutoRefresh();
  const { data, error } = useLoader(getCampManagerDashboard, `camp-dashboard-${tick}`);

  if (error && !data) {
    return <p className="alert alert--error" role="alert"><strong>Could not load the dashboard.</strong> {apiError(error).message}</p>;
  }
  if (!data) {
    return (
      <ul className="dash-stats" aria-busy="true">
        {[1, 2, 3].map((n) => (
          <li key={n} className="card" style={{ padding: "1.5rem" }}><Skeleton width="50%" /><br /><Skeleton width="30%" height="1.75rem" /></li>
        ))}
      </ul>
    );
  }

  return (
    <>
      <ul className="dash-stats">
        <li><StatCard label="Upcoming camps" value={data.upcoming} tone="teal" icon="calendar" to={`${BASE}/plan-camp`}
          note={data.nextCamp ? `Next: ${showTime(data.nextCamp.startsAt)}` : "None scheduled"} /></li>
        <li><StatCard label="Pending approval" value={data.pendingApproval} tone="amber" icon="alert-circle"
          to={`${BASE}/plan-camp`} note="With the Medical Officer" /></li>
        <li><StatCard label="Pre-registered donors" value={data.registeredDonors} tone="blue" icon="user"
          to={`${BASE}/registrations`} note="Across upcoming camps" /></li>
      </ul>
      {!data.upcoming && !data.pendingApproval && (
        <EmptyState icon="calendar" title="No active camps" text="Plan a camp and submit it for approval."
          action={<Link className="btn btn--primary" to={`${BASE}/plan-camp`}>Plan a camp</Link>} />
      )}
    </>
  );
}