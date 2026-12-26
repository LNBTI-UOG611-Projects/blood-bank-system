import { useNavigate } from "react-router-dom";
import AuthLayout from "../../layouts/AuthLayout";
import useAuth from "../../controllers/useAuth";
import { ROLES } from "../../utils/roles";

/**
 * First merge to main (landing, login, register only): after logging in you land here.
 * The real role dashboards replace this page in the next merge, after supervisor approval.
 */
export default function DashboardComingSoon() {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const roleLabel = ROLES[user?.role]?.label || user?.role;

  const signOut = async () => {
    await logout();
    navigate("/login", { replace: true });
  };

  return (
    <AuthLayout headline={`Welcome, ${user?.fullName || ""}`} text={`You are logged in as ${roleLabel}.`}>
      <p className="muted">Your dashboard is coming in the next update.</p>
      <button type="button" className="btn btn--primary btn--block" onClick={signOut}>Log out</button>
    </AuthLayout>
  );
}
