import "./BloodStockCard.css";

export default function BloodStockCard({
  bloodGroup,
  componentLabel,
  availableUnits,
}) {
  return (
    <article
      className="blood-stock-card"
      aria-label={`${bloodGroup} ${componentLabel}: ${availableUnits} units available`}
    >
      <div className="blood-stock-card__header">
        <strong className="blood-stock-card__group">{bloodGroup}</strong>
        <span className={`blood-stock-card__availability${availableUnits > 0 ? "" : " is-empty"}`}>
          {availableUnits > 0 ? "Available" : "No stock"}
        </span>
      </div>

      <p className="blood-stock-card__component">{componentLabel}</p>

      <p className="blood-stock-card__quantity">
        <strong>{availableUnits}</strong>
        <span>{availableUnits === 1 ? " unit" : " units"}</span>
      </p>
    </article>
  );
}