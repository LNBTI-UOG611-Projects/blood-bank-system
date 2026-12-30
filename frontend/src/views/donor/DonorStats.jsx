import { Skeleton, StatCard } from "../../components/ui";
import useAutoRefresh from "../../controllers/useAutoRefresh";
import useLoader from "../../controllers/useLoader";
import { apiError, getDonorHome } from "../../services/donor.service";

const BASE = "/dashboard/donor";
const DAY = 24 * 60 * 60 * 1000;
const showDate = (value) =>
  new Intl.DateTimeFormat("en-GB", { day: "2-digit", month: "short", year: "numeric", timeZone: "Asia/Colombo" }).format(new Date(value));

// The date comes from the synthetic rule in Rule settings; the staff still check every donor.
function eligibility(date) {
  if (!date) return { value: "—", note: "Shown after your first donation" };
  const days = Math.ceil((new Date(`${date}T00:00:00+05:30`) - new Date()) / DAY);
  if (days <= 0) return { value: showDate(date), note: "Date reached: you can book a camp" };
  return { value: showDate(date), note: days === 1 ? "Tomorrow" : `In ${days} days` };
}

/** Donor home: three real numbers of the logged-in donor. */
export default function DonorStats() {
  const tick = useAutoRefresh();
  const { data, error } = useLoader(getDonorHome, `donor-home-${tick}`);

  if (error && !data) {
    return <p className="alert alert--error" role="alert"><strong>Could not load the dashboard.</strong> {apiError(error).message}</p>;
  }
  if (!data) {
    return (
      <ul className="dash-stats" aria-busy="true">
        {[1, 2, 3].map((n) => (
          <li key={n} className="card" style={{ padding: "1.5rem" }}>
            <Skeleton width="50%" />
            <br />
            <Skeleton width="30%" height="1.75rem" />
          </li>
        ))}
      </ul>
    );
  }

  const { summary, nextBooking } = data;
  const next = eligibility(summary.nextEligible);

  return (
    <ul className="dash-stats">
      <li><StatCard label="Next eligible date" value={next.value} note={next.note} tone="teal" icon="calendar" to={`${BASE}/my-donations`} /></li>
      <li>
        <StatCard label="Total donations" value={summary.total} tone="red" icon="droplet" to={`${BASE}/my-donations`}
          note={summary.lastDonation ? `Last on ${showDate(summary.lastDonation)}` : "No donations yet"} />
      </li>
      <li>
        <StatCard label="Next appointment" value={nextBooking ? showDate(nextBooking.at) : "—"} tone="blue" icon="check-circle"
          note={nextBooking ? nextBooking.venue : "Find a camp and book"} to={`${BASE}/upcoming-camps`} />
      </li>
    </ul>
  );
}
