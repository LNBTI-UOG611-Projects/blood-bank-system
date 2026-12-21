import { useContext } from "react";
import { NavLink, Outlet, useNavigate } from "react-router-dom";
import { AuthContext } from "../context/AuthContext.js";
import "./DashboardLayout.css";

const NAVIGATION = {
  hospital_requester: [["Dashboard", "/hospital/dashboard"], ["New request", "/hospital/newRequest"], ["My requests", "/hospital/requests"], ["Blood stock", "/hospital/stock"], ["Profile", "/hospital/profile"]],
  technician: [["Dashboard", "/technician/dashboard"], ["Pre-check & donation", "/technician/donations"], ["Blood units", "/technician/units"], ["Issue units", "/technician/issues"], ["Deferrals", "/technician/deferrals"]],
};

export default function DashboardLayout() {
  const auth = useContext(AuthContext);
  const navigate = useNavigate();
  const roleLabel = auth.user.role === "technician" ? "Blood Bank Technician" : "Hospital Requester";
  async function signOut() { await auth.logout(); navigate("/login", { replace: true }); }
  return <div className="app-shell"><aside className="app-sidebar">
    <div className="app-brand"><strong>BBDMS</strong><span>Blood Bank & Donor System</span></div>
    <p className="app-role">{roleLabel}</p>
    <nav aria-label={`${roleLabel} navigation`}>{NAVIGATION[auth.user.role].map(([label, path]) => <NavLink key={path} to={path} className={({ isActive }) => isActive ? "active" : ""}>{label}</NavLink>)}</nav>
    <div className="app-account"><strong>{auth.user.full_name}</strong><span>{auth.user.institution?.name}</span><button type="button" onClick={signOut}>Log out</button></div>
  </aside><div className="app-main"><Outlet /></div></div>;
}
