import { Link } from "react-router-dom";
import { BarChart, Card, DonutChart, Skeleton, StatCard } from "../../components/ui";
import useLoader from "../../controllers/useLoader";
import { getAdminStats } from "../../services/admin.service";
import { ROLES } from "../../utils/roles";

const ROLE_TONES = ["red", "teal", "blue", "amber", "green", "gray", "purple", "slate"];

/** Admin home: live numbers and two small charts from GET /admin/stats. */
export default function AdminStats() {
  const { data } = useLoader(getAdminStats, "admin-stats");
  const base = "/dashboard/admin";

  if (!data) {
    return (
      <ul className="dash-stats" aria-busy="true">
        {[1, 2, 3].map((n) => (
          <li key={n} className="card" style={{ padding: "1.5rem" }}>
            <Skeleton width="40%" />
            <br />
            <Skeleton width="25%" height="1.75rem" />
          </li>
        ))}
      </ul>
    );
  }

  const roles = Object.keys(ROLES)
    .map((key, i) => ({ label: ROLES[key].label, value: data.users.byRole[key] || 0, tone: ROLE_TONES[i] }))
    .filter((r) => r.value > 0);

  return (
    <>
      <ul className="dash-stats">
        <li>
          <StatCard label="User accounts" value={data.users.total} note={`${data.users.disabled} disabled`}
            tone="blue" icon="user" to={`${base}/users`} />
        </li>
        <li>
          <StatCard label="Blood banks" value={data.institutions.bloodBanks}
            note={`${data.institutions.links} hospital links`} tone="red" icon="droplet" to={`${base}/banks-and-hospitals`} />
        </li>
        <li>
          <StatCard label="Audit events today" value={data.audit.today}
            note={`${data.audit.deniedLast7Days} blocked attempts in 7 days`} tone="amber" icon="shield" to={`${base}/audit-log`} />
        </li>
      </ul>

      <div className="dash-grid">
        <Card title="Active accounts by role" icon="user" action={<Link to={`${base}/users`} className="text-link">Manage</Link>}>
          <DonutChart data={roles} caption="accounts" />
        </Card>
        <Card title="Institutions" icon="building"
          action={<Link to={`${base}/banks-and-hospitals`} className="text-link">Manage</Link>}>
          <BarChart label="Institutions"
            data={[
              { label: "Blood banks", value: data.institutions.bloodBanks, tone: "red" },
              { label: "Hospitals", value: data.institutions.hospitals, tone: "blue" },
              { label: "Hospital links", value: data.institutions.links, tone: "teal" },
              { label: "Switched off", value: data.institutions.inactive, tone: "gray" },
            ]} />
        </Card>
      </div>
    </>
  );
}
