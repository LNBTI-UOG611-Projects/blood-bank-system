import { useEffect } from "react";
import { Routes, Route, Navigate, useLocation, useParams } from "react-router-dom";
import LandingPage from "../views/public/LandingPage";
import LoginPage from "../views/auth/LoginPage";
import RegisterPage from "../views/auth/RegisterPage";
import ForgotPasswordPage from "../views/auth/ForgotPasswordPage";
import DashboardComingSoon from "../views/dashboard/DashboardComingSoon";
import HospitalRequesterArea from "../views/hospitalRequester/HospitalRequesterArea";
import SystemCheckPage from "../views/SystemCheckPage";
import NotFoundPage from "../views/NotFoundPage";
import ProtectedRoute from "./ProtectedRoute";
import useAuth from "../controllers/useAuth";
import { dashboardPath } from "../utils/roles";

/** On every route change: jump to #section if the URL has one, else scroll to the top. */
function ScrollManager() {
  const { pathname, hash } = useLocation();

  useEffect(() => {
    if (hash) {
      const el = document.getElementById(hash.slice(1));
      if (el) {
        el.scrollIntoView();
        return;
      }
    }
    window.scrollTo(0, 0);
  }, [pathname, hash]);

  return null;
}

/** /dashboard on its own sends you to your role's dashboard. */
function DashboardRedirect() {
  const { user, ready } = useAuth();
  if (!ready) return null;
  return <Navigate to={user ? dashboardPath(user.role) : "/login"} replace />;
}

/** Hospital Requester pages are ready; other roles still see "coming soon". */
function RoleHome() {
  const { roleSlug } = useParams();
  return roleSlug === "hospital" ? <HospitalRequesterArea /> : <DashboardComingSoon />;
}

export default function AppRoutes() {
  return (
    <>
      <ScrollManager />
      <Routes>
        <Route path="/" element={<LandingPage />} />
        <Route path="/login" element={<LoginPage />} />
        <Route path="/register" element={<RegisterPage />} />
        <Route path="/forgot-password" element={<ForgotPasswordPage />} />
        <Route path="/system-check" element={<SystemCheckPage />} />

        {/* Role dashboards: /dashboard/donor, /dashboard/technician, ...
            (first merge: a "coming soon" page; the real dashboards come with the next merge) */}
        <Route path="/dashboard" element={<DashboardRedirect />} />
        <Route
          path="/dashboard/:roleSlug/:section?"
          element={
            <ProtectedRoute>
              <RoleHome />
            </ProtectedRoute>
          }
        />

        <Route path="*" element={<NotFoundPage />} />
      </Routes>
    </>
  );
}
