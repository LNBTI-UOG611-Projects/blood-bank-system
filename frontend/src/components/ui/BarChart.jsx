import "./ui.css";

/**
 * Simple horizontal bars, e.g. units per blood group.
 * data: [{ label: "O+", value: 42, tone: "red" }]   (tone: red | teal | blue | amber | green | gray)
 */
export default function BarChart({ data, label }) {
  const max = Math.max(1, ...data.map((d) => d.value));
  return (
    <ul className="bar-chart" aria-label={label}>
      {data.map((d) => (
        <li key={d.label} className="bar-chart__row">
          <span>{d.label}</span>
          <span className="bar-chart__track">
            <span className={`bar-chart__fill tone-${d.tone || "red"}`} style={{ width: `${(d.value / max) * 100}%` }} />
          </span>
          <span className="bar-chart__value">{d.value.toLocaleString("en-LK")}</span>
        </li>
      ))}
    </ul>
  );
}
