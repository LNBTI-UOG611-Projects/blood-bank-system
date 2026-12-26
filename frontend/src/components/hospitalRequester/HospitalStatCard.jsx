import "./HospitalStatCard.css";

export default function HospitalStatCard({
  label,
  value,
  description,
  tone = "default",
}) {
  return (
    <article className={`hospital-stat-card hospital-stat-card--${tone}`}>
      <p className="hospital-stat-card__label">{label}</p>
      <strong className="hospital-stat-card__value">{value}</strong>
      <p className="hospital-stat-card__description">{description}</p>
    </article>
  );
}
