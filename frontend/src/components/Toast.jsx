import Icon from "./Icon";

const ICONS = { success: "check-circle", error: "alert-circle", info: "info" };

/** One pop-up message. Errors use role="alert" so screen readers announce them at once. */
export default function Toast({ type, title, message, onClose }) {
  return (
    <div className={`toast toast--${type}`} role={type === "error" ? "alert" : "status"}>
      <span className="toast__icon">
        <Icon name={ICONS[type]} />
      </span>
      <div className="toast__body">
        <strong className="toast__title">{title}</strong>
        {message && <p className="toast__message">{message}</p>}
      </div>
      <button type="button" className="toast__close" onClick={onClose} aria-label="Close message">
        <Icon name="x" />
      </button>
    </div>
  );
}
