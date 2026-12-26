import { useEffect, useRef, useState } from "react";
import { NavLink, useNavigate } from "react-router-dom";
import Logo from "../components/Logo";
import Icon from "../components/Icon";
import { Avatar } from "../components/ui";
import useAuth from "../controllers/useAuth";
import useToast from "../controllers/useToast";
import { ROLES, toSlug } from "../utils/roles";
import { formatDate } from "../utils/format";
import "./DashboardLayout.css";

/**
 * Sidebar (menu, Log out, profile) and top bar shared by every role's dashboard.
 * Under 900px the sidebar becomes a slim top bar with a hamburger button; the same menu
 * slides in from the left as a panel (closes on a link, the backdrop, the X or Escape).
 */
export default function DashboardLayout({ title, subtitle, children }) {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const toast = useToast();
  const role = ROLES[user.role];
  const base = `/dashboard/${role.slug}`;
  const [menuOpen, setMenuOpen] = useState(false);
  const burgerRef = useRef(null);
  const panelRef = useRef(null);

  // While the phone menu is open: Escape closes it, the page behind does not scroll,
  // and keyboard focus moves into the menu (and back to the button when it closes)
  useEffect(() => {
    if (!menuOpen) return undefined;
    const onKey = (e) => e.key === "Escape" && setMenuOpen(false);
    const burger = burgerRef.current;
    document.addEventListener("keydown", onKey);
    document.body.style.overflow = "hidden";
    panelRef.current?.querySelector("a, button")?.focus();
    return () => {
      document.removeEventListener("keydown", onKey);
      document.body.style.overflow = "";
      burger?.focus();
    };
  }, [menuOpen]);

  const handleLogout = async () => {
    await logout(); // the API cancels every token for this user (AD-5)
    toast.info("You have logged out", "See you next time.");
    navigate("/login", { replace: true });
  };

  return (
    <div className="dash">
      <aside className={`dash__sidebar${menuOpen ? " is-open" : ""}`}>
        <div className="dash__brand">
          <Logo />
          <button type="button" ref={burgerRef} className="dash__burger" onClick={() => setMenuOpen(true)}
            aria-label="Open menu" aria-expanded={menuOpen} aria-controls="dash-panel">
            <Icon name="menu" />
          </button>
        </div>

        {/* Tapping any link inside (menu or profile) closes the phone menu */}
        <div id="dash-panel" ref={panelRef} className="dash__panel"
          onClick={(e) => e.target.closest("a") && setMenuOpen(false)}>
          <div className="dash__panel-head">
            <p className="dash__panel-role">{role.label}</p>
            <button type="button" className="dash__close" onClick={() => setMenuOpen(false)} aria-label="Close menu">
              <Icon name="x" />
            </button>
          </div>
          <p className="dash__role">{role.label}</p>
          <nav aria-label="Dashboard">
            <ul className="dash__menu">
              {role.menu.map((item, i) => (
                <li key={item}>
                  <NavLink
                    to={i === 0 ? base : `${base}/${toSlug(item)}`}
                    end={i === 0}
                    className={({ isActive }) => `dash__link${isActive ? " is-active" : ""}`}
                  >
                    {item}
                  </NavLink>
                </li>
              ))}
            </ul>
          </nav>

          {/* Bottom of the sidebar: Log out in ONE click, and the profile card opens "My profile" */}
          <div className="dash__footer">
            <button type="button" className="dash__logout" onClick={handleLogout} aria-label="Log out">
              <Icon name="log-out" /> <span>Log out</span>
            </button>
            <NavLink
              to={`${base}/account`}
              className={({ isActive }) => `dash__profile${isActive ? " is-active" : ""}`}
              aria-label={`My profile: ${user.fullName}`}
            >
              <Avatar name={user.fullName} src={user.avatar} size="md" />
              <span className="dash__user-text">
                <strong>{user.fullName}</strong>
                <span>{user.institution?.name || role.label}</span>
              </span>
              <Icon name="arrow-right" className="dash__profile-arrow" />
            </NavLink>
          </div>
        </div>
        {menuOpen && <div className="dash__backdrop" onClick={() => setMenuOpen(false)} aria-hidden="true" />}
      </aside>

      <div className="dash__main">
        <header className="dash__topbar">
          <div>
            <h1 className="dash__title">{title}</h1>
            {subtitle && <p className="dash__subtitle">{subtitle}</p>}
          </div>
          <span className="dash__date">
            <Icon name="calendar" /> {formatDate(new Date().toISOString())}
          </span>
        </header>
        <main className="dash__content">{children}</main>
      </div>
    </div>
  );
}
