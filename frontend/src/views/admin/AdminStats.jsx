import useLoader from "../../controllers/useLoader";
import { listInstitutions, listUsers } from "../../services/admin.service";

async function loadStats() {
  const [all, disabled, places] = await Promise.all([
    listUsers(),
    listUsers({ status: "disabled" }),
    listInstitutions({ status: "active" }),
  ]);
  return {
    users: all.meta.total,
    disabled: disabled.meta.total,
    banks: places.filter((p) => p.kind === "blood_bank").length,
    hospitals: places.filter((p) => p.kind === "hospital").length,
  };
}

/** Admin home: real numbers from the API (replaces the sample figures). */
export default function AdminStats() {
  const { data } = useLoader(loadStats, "admin-stats");
  const value = (n) => (data ? n : "…");

  const stats = [
    { label: "User accounts", value: value(data?.users), note: data ? `${data.disabled} disabled` : "Loading", tone: "blue" },
    { label: "Blood banks", value: value(data?.banks), note: "Active", tone: "red" },
    { label: "Hospitals", value: value(data?.hospitals), note: "Active", tone: "teal" },
  ];

  return (
    <ul className="dash-stats">
      {stats.map((stat) => (
        <li key={stat.label} className={`dash-card dash-stat dash-stat--${stat.tone}`}>
          <span className="dash-stat__label">{stat.label}</span>
          <strong className="dash-stat__value">{stat.value}</strong>
          <span className="dash-stat__note">{stat.note}</span>
        </li>
      ))}
    </ul>
  );
}
