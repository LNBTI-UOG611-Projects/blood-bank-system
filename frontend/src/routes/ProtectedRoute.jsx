import { Navigate, useLocation, useParams } from "react-router-dom";
import useAuth from "../controllers/useAuth";
import { dashboardPath, roleFromSlug } from "../utils/roles";

/**
 * Guards the dashboard URLs. This only decides what to SHOW;
 * the API still checks every request itself (hiding a screen is not security, PRD §7.1).
 * - Still checking a saved token → wait.
 * - Not logged in → /login.
 * - Logged in, but the URL is another role's dashboard → your own dashboard.
 */
export default function ProtectedRoute({ children }) {
  const { user, ready } = useAuth();
  const { roleSlug } = useParams();
  const location = useLocation();

  if (!ready) {
    return <p style={{ padding: "2rem", textAlign: "center" }}>Checking your session…</p>;
  }

  if (!user) {
    return <Navigate to="/login" replace state={{ from: location.pathname }} />;
  }

  if (roleFromSlug(roleSlug) !== user.role) {
    return <Navigate to={dashboardPath(user.role)} replace />;
  }

  return children;
}
