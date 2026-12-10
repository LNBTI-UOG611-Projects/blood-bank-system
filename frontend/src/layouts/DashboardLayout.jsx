import { NavLink, useNavigate } from "react-router-dom";
import Logo from "../components/Logo";
import ProfileMenu from "./ProfileMenu";
import useAuth from "../controllers/useAuth";
import useToast from "../controllers/useToast";
import { ROLES, toSlug } from "../utils/roles";
import "./DashboardLayout.css";

/** Sidebar (menu + profile) and top bar shared by every role's dashboard. */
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
        {/* Profile + Log out, close to the menu so the mouse does not travel far */}
        <ProfileMenu user={user} roleLabel={role.label} onLogout={handleLogout} />
      </aside>

      <div className="dash__main">
        <header className="dash__topbar">
          <div>
            <h1 className="dash__title">{title}</h1>
            {subtitle && <p className="dash__subtitle">{subtitle}</p>}
          </div>
        </header>
        <main className="dash__content">{children}</main>
      </div>
    </div>
  );
}
