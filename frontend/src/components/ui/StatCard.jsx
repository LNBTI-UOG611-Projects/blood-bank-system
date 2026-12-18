import { Link } from "react-router-dom";
import Icon from "../Icon";
import useCountUp from "./useCountUp";
import "./ui.css";

const DEFAULT_ICON = { red: "droplet", teal: "check-circle", blue: "info", amber: "alert-circle", green: "check-circle" };

/**
 * One number with a label, e.g. "Pending requests 7".
 * tone: red | teal | blue | amber | green.  to: makes the whole card a link.
 */
export default function StatCard({ label, value, note, tone = "red", icon, to }) {
  const shown = useCountUp(value);
  const content = (
    <>
      <span className="stat-card__icon" aria-hidden="true">
        <Icon name={icon || DEFAULT_ICON[tone] || "droplet"} />
      </span>
      <span className="stat-card__text">
        <span className="stat-card__label">{label}</span>
        <strong className="stat-card__value">{typeof shown === "number" ? shown.toLocaleString("en-LK") : shown}</strong>
        {note && <span className="stat-card__note">{note}</span>}
      </span>
    </>
  );

  return to ? (
    <Link to={to} className={`stat-card stat-card--${tone}`}>
      {content}
    </Link>
  ) : (
    <div className={`stat-card stat-card--${tone}`}>{content}</div>
  );
}
