import Icon from "../Icon";
import "./ui.css";

/** Title of a page with an optional icon, one line of help, and buttons on the right. */
export default function PageHeader({ title, description, icon, actions }) {
  return (
    <header className="page-header">
      {icon && (
        <span className="page-header__icon" aria-hidden="true">
          <Icon name={icon} />
        </span>
      )}
      <div className="page-header__text">
        <h2>{title}</h2>
        {description && <p>{description}</p>}
      </div>
      {actions && <div className="page-header__actions">{actions}</div>}
    </header>
  );
}
