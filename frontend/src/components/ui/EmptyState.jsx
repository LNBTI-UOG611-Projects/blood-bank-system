import Icon from "../Icon";
import "./ui.css";

/** Shown when a list is empty or a page is not built yet: icon, short title, one line, optional button. */
export default function EmptyState({ icon = "droplet", title, text, action }) {
  return (
    <div className="empty-state">
      <span className="empty-state__icon" aria-hidden="true">
        <Icon name={icon} />
      </span>
      <h3>{title}</h3>
      {text && <p>{text}</p>}
      {action}
    </div>
  );
}
