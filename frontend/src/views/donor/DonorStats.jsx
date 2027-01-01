import { Link } from "react-router-dom";
import { BloodGroupChip, EmptyState, Skeleton, StatCard } from "../../components/ui";
import useAutoRefresh from "../../controllers/useAutoRefresh";
import useLoader from "../../controllers/useLoader";
import { apiError, getDonorDashboard } from "../../services/donor.service";

const BASE = "/dashboard/donor";
const showDate = (v) => (v ? v.slice(0, 10) : "—");

/** Donor home: real numbers from the donor's own record. */
export default function DonorStats() {
  const tick = useAutoRefresh();
  const { data, error } = useLoader(getDonorDashboard, `donor-dashboard-${tick}`);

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
  if (!data.profileCompleted) {
    return (
      <EmptyState icon="user" title="Complete your donor profile"
        text="Add your details so you can pre-register for camps."
        action={<Link className="btn btn--primary" to={`${BASE}/profile`}>Complete profile</Link>} />
    );
  }

  return (
    <ul className="dash-stats">
      <li><StatCard label="Next eligible date" value={showDate(data.nextEligible)} tone="teal" icon="calendar"
        note={data.lastDonation ? `Last donation ${showDate(data.lastDonation)}` : "No donation yet"} /></li>
      <li><StatCard label="Total donations" value={data.totalDonations} tone="red" icon="droplet" to={`${BASE}/my-donations`}
        note="Completed" /></li>
      <li><StatCard label="Next camp" value={data.nextCamp ? showDate(data.nextCamp.startsAt) : "—"} tone="blue" icon="calendar"
        to={`${BASE}/upcoming-camps`} note={data.nextCamp?.name || "Not registered"} /></li>
      {data.bloodGroup && (
        <li className="card" style={{ padding: "1.5rem" }}>
          <p className="muted">Your blood group</p>
          <BloodGroupChip group={data.bloodGroup} size="lg" />
        </li>
      )}
    </ul>
  );
}