import Icon from "../Icon";
import "./ui.css";

/** A white box with an optional title row (icon + title + something on the right). */
export default function Card({ title, icon, action, children, className = "" }) {
  return (
    <section className={`card ${className}`}>
      {(title || action) && (
        <div className="card__head">
          {title && (
            <h3 className="card__title">
              {icon && <Icon name={icon} />} {title}
            </h3>
          )}
          {action}
        </div>
      )}
      <div className="card__body">{children}</div>
    </section>
  );
}
