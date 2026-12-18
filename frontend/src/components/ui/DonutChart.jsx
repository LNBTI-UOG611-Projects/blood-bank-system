import "./ui.css";

/**
 * Parts of a whole, e.g. accounts by role.
 * data: [{ label: "Donors", value: 12, tone: "red" }]; the total is shown in the middle.
 */
export default function DonutChart({ data, caption = "total" }) {
  const total = data.reduce((sum, d) => sum + d.value, 0);
  const r = 52;
  const circumference = 2 * Math.PI * r;
  let offset = 0;

  return (
    <div className="donut">
      <svg className="donut__svg" viewBox="0 0 148 148" role="img"
        aria-label={data.map((d) => `${d.label}: ${d.value}`).join(", ")}>
        <circle cx="74" cy="74" r={r} fill="none" stroke="var(--color-bg)" strokeWidth="18" />
        {total > 0 &&
          data.map((d) => {
            const length = (d.value / total) * circumference;
            const piece = (
              <circle key={d.label} className={`tone-${d.tone || "red"}`} cx="74" cy="74" r={r} fill="none"
                strokeWidth="18" strokeDasharray={`${length} ${circumference - length}`}
                strokeDashoffset={-offset} transform="rotate(-90 74 74)" />
            );
            offset += length;
            return piece;
          })}
        <text x="74" y="72" textAnchor="middle" className="donut__total">{total}</text>
        <text x="74" y="92" textAnchor="middle" className="donut__caption">{caption}</text>
      </svg>
      <ul className="donut__legend">
        {data.map((d) => (
          <li key={d.label}>
            <span className={`swatch tone-${d.tone || "red"}`} aria-hidden="true" />
            {d.label}
            <strong>{d.value}</strong>
          </li>
        ))}
      </ul>
    </div>
  );
}
