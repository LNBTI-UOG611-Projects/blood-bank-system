import { NavLink, useNavigate } from "react-router-dom";
import Logo from "../components/Logo";
import Icon from "../components/Icon";
import { Avatar } from "../components/ui";
import useAuth from "../controllers/useAuth";
import useToast from "../controllers/useToast";
import { ROLES, toSlug } from "../utils/roles";
import { formatDate } from "../utils/format";
import "./DashboardLayout.css";

/** Sidebar (menu, Log out, profile) and top bar shared by every role's dashboard. */
export default function DashboardLayout({ title, subtitle, children }) {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const toast = useToast();
  const role = ROLES[user.role];
  const base = `/dashboard/${role.slug}`;

  const handleLogout = async () => {
    await logout(); // the API cancels every token for this user (AD-5)
    toast.info("You have logged out", "See you next time.");
    navigate("/login", { replace: true });
  };

  return (
    <div className="dash">
      <aside className="dash__sidebar">
        <Logo />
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
