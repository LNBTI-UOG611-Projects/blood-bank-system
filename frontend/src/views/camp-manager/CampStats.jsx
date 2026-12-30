import { Skeleton, StatCard } from "../../components/ui";
import useAutoRefresh from "../../controllers/useAutoRefresh";
import useLoader from "../../controllers/useLoader";
import { apiError, getCampDashboard } from "../../services/camp.service";
import "../bank-manager/bank-manager.css"; // the 4-number row

const BASE = "/dashboard/camp-manager";
const showDate = (value) =>
  new Intl.DateTimeFormat("en-GB", { day: "2-digit", month: "short", timeZone: "Asia/Colombo" }).format(new Date(value));

/** Camp manager home: real numbers of this blood bank's camps. */
export default function CampStats() {
  const tick = useAutoRefresh();
  const { data, error } = useLoader(getCampDashboard, `camp-dashboard-${tick}`);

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

  return (
    <ul className="dash-stats dash-stats--4">
      <li>
        <StatCard label="Upcoming camps" value={data.upcoming} tone="teal" icon="calendar" to={`${BASE}/plan-camp`}
          note={data.nextCamp ? `Next on ${showDate(data.nextCamp.startsAt)}` : "None published"} />
      </li>
      <li><StatCard label="Pending approval" value={data.pending} note="With the Medical Officer" tone="amber" icon="check-circle" to={`${BASE}/plan-camp`} /></li>
      <li><StatCard label="Pre-registered donors" value={data.booked} note="Across upcoming camps" tone="blue" icon="user" to={`${BASE}/registrations`} /></li>
      <li><StatCard label="Sponsor offers" value={data.offers} note="Waiting for your answer" tone="red" icon="heart" to={`${BASE}/sponsors`} /></li>
    </ul>
  );
}
