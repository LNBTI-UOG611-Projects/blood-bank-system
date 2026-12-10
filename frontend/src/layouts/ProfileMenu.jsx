import { useEffect, useId, useRef, useState } from "react";
import Icon from "../components/Icon";

function initials(name) {
  return name
    .replace(/^(Dr\.|Mr\.|Ms\.|Mrs\.)\s*/i, "")
    .split(/\s+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((w) => w[0].toUpperCase())
    .join("");
}

/**
 * The profile card at the bottom of the sidebar (top right on phones).
 * Click it (or press Enter/Space) to open a small menu with your details and "Log out".
 * Esc or a click outside closes it.
 */
export default function ProfileMenu({ user, roleLabel, onLogout }) {
  const [open, setOpen] = useState(false);
  const [busy, setBusy] = useState(false);
  const rootRef = useRef(null);
  const buttonRef = useRef(null);
  const menuId = useId();

  useEffect(() => {
    if (!open) return undefined;
    rootRef.current.querySelector("[role=menuitem]")?.focus();

    const onClick = (e) => {
      if (!rootRef.current.contains(e.target)) setOpen(false);
    };
    const onKey = (e) => {
      if (e.key === "Escape") {
        setOpen(false);
        buttonRef.current.focus();
      }
    };
    document.addEventListener("mousedown", onClick);
    document.addEventListener("keydown", onKey);
    return () => {
      document.removeEventListener("mousedown", onClick);
      document.removeEventListener("keydown", onKey);
    };
  }, [open]);

  const handleLogout = async () => {
    setBusy(true);
    await onLogout();
  };

  const place = user.institution?.name || roleLabel;

  return (
    <div className="profile" ref={rootRef}>
      {open && (
        <div id={menuId} className="profile__menu" role="menu" aria-label="Account">
          <div className="profile__details">
            <strong>{user.fullName}</strong>
            <span>{user.email}</span>
            <span className="badge badge--red">{roleLabel}</span>
            {user.institution && <span>{user.institution.name}</span>}
          </div>
          <button type="button" role="menuitem" className="profile__item profile__item--danger" onClick={handleLogout} disabled={busy}>
            {busy ? <span className="spinner" aria-hidden="true" /> : <Icon name="log-out" />}
            Log out
          </button>
        </div>
      )}
      <button
        ref={buttonRef}
        type="button"
        className="profile__button"
        aria-haspopup="menu"
        aria-expanded={open}
        aria-controls={open ? menuId : undefined}
        aria-label={`Account menu for ${user.fullName}`}
        onClick={() => setOpen((o) => !o)}
      >
        <span className="dash__avatar" aria-hidden="true">{initials(user.fullName)}</span>
        <span className="dash__user-text">
          <strong>{user.fullName}</strong>
          <span>{place}</span>
        </span>
        <Icon name="chevron-down" className="profile__chevron" />
      </button>
    </div>
  );
}
