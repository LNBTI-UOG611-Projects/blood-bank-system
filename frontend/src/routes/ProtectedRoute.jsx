import { useContext } from "react";
import { Navigate, Outlet } from "react-router-dom";
import { AuthContext } from "../context/AuthContext.js";

export default function ProtectedRoute({ allowedRoles }) {
  const auth = useContext(AuthContext);
  if (auth.loading) return <p className="app-loading">Restoring session…</p>;
  if (!auth.user) return <Navigate to="/login" replace />;
  if (!allowedRoles.includes(auth.user.role)) {
    return <Navigate to="/unsupported" replace />;
  }
  return <Outlet />;
}
