import { useContext, useState } from "react";
import { NavLink, Outlet, useNavigate } from "react-router-dom";
import { AuthContext } from "../context/AuthContext.js";
import "./DashboardLayout.css";

const NAVIGATION = {
  hospital_requester: [["Dashboard", "/hospital/dashboard"], ["New request", "/hospital/newRequest"], ["My requests", "/hospital/requests"], ["Blood stock", "/hospital/stock"], ["Profile", "/hospital/profile"]],
  technician: [["Dashboard", "/technician/dashboard"], ["Pre-check & donation", "/technician/donations"], ["Blood units", "/technician/units"], ["Issue units", "/technician/issues"], ["Deferrals", "/technician/deferrals"]],
  sponsor: [["Dashboard", "/sponsor/dashboard"], ["Offer sponsorship", "/sponsor/offer"], ["My sponsorships", "/sponsor/offers"], ["Upcoming camps", "/sponsor/camps"], ["Sponsor profile", "/sponsor/profile"]],
};

const ROLE_LABELS = {
  hospital_requester: "Hospital Requester",
  technician: "Blood Bank Technician",
  sponsor: "Sponsor",
};

export default function DashboardLayout() {
  const auth = useContext(AuthContext);
  const navigate = useNavigate();
  const [menuOpen, setMenuOpen] = useState(false);
  const roleLabel = ROLE_LABELS[auth.user.role] || auth.user.role;

  async function signOut() {
    await auth.logout();
    navigate("/login", { replace: true });
  }

  return (
    <div className="app-shell">
      <button
        type="button"
        className="app-menu-button"
        aria-controls="role-navigation"
        aria-expanded={menuOpen}
        onClick={() => setMenuOpen((open) => !open)}
      >
        {menuOpen ? "Close menu" : "Menu"}
      </button>

      {menuOpen && (
        <button
          type="button"
          className="app-sidebar-backdrop"
          aria-label="Close navigation"
          onClick={() => setMenuOpen(false)}
        />
      )}

      <aside id="role-navigation" className={`app-sidebar${menuOpen ? " is-open" : ""}`}>
        <div className="app-brand"><strong>BBDMS</strong><span>Blood Bank &amp; Donor System</span></div>
        <p className="app-role">{roleLabel}</p>
        <nav aria-label={`${roleLabel} navigation`}>
          {NAVIGATION[auth.user.role].map(([label, path]) => (
            <NavLink
              key={path}
              to={path}
              className={({ isActive }) => isActive ? "active" : ""}
              onClick={() => setMenuOpen(false)}
            >
              {label}
            </NavLink>
          ))}
        </nav>
        <div className="app-account">
          <strong>{auth.user.full_name}</strong>
          <span>{auth.user.institution?.name || "Independent sponsor account"}</span>
          <button type="button" onClick={signOut}>Log out</button>
        </div>
      </aside>
      <div className="app-main"><Outlet /></div>
    </div>
  );
}
