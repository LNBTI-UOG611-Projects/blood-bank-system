import { BrowserRouter, Navigate, Route, Routes, useNavigate } from "react-router-dom";
import { AuthProvider } from "./context/AuthProvider.jsx";
import ProtectedRoute from "./routes/ProtectedRoute.jsx";
import DashboardLayout from "./layouts/DashboardLayout.jsx";
import LoginPage from "./views/auth/LoginPage.jsx";
import HospitalDashboardPage from "./views/hospitalRequester/HospitalDashboardPage.jsx";
import NewBloodRequestPage from "./views/hospitalRequester/NewBloodRequestPage.jsx";
import MyRequestsPage from "./views/hospitalRequester/MyRequestsPage.jsx";
import BloodStockPage from "./views/hospitalRequester/BloodStockPage.jsx";
import HospitalProfilePage from "./views/hospitalRequester/HospitalProfilePage.jsx";
import TechnicianDashboardPage from "./views/technician/TechnicianDashboardPage.jsx";
import PrecheckDonationPage from "./views/technician/PrecheckDonationPage.jsx";
import BloodUnitsPage from "./views/technician/BloodUnitsPage.jsx";
import IssueUnitsPage from "./views/technician/IssueUnitsPage.jsx";
import DeferralsPage from "./views/technician/DeferralsPage.jsx";
import RoleUnavailablePage from "./views/RoleUnavailablePage.jsx";

function HospitalDashboardRoute() {
  const navigate = useNavigate();
  return <HospitalDashboardPage onNavigate={(page) => navigate(`/hospital/${page}`)} />;
}

function NewRequestRoute() {
  const navigate = useNavigate();
  return <NewBloodRequestPage onCreated={() => navigate("/hospital/requests")} />;
}

export default function App() {
  return (
    <BrowserRouter>
      <AuthProvider>
        <Routes>
          <Route path="/login" element={<LoginPage />} />
          <Route path="/unsupported" element={<RoleUnavailablePage />} />
          <Route element={<ProtectedRoute allowedRoles={["hospital_requester"]} />}>
            <Route element={<DashboardLayout />}>
              <Route path="/hospital/dashboard" element={<HospitalDashboardRoute />} />
              <Route path="/hospital/newRequest" element={<NewRequestRoute />} />
              <Route path="/hospital/requests" element={<MyRequestsPage />} />
              <Route path="/hospital/stock" element={<BloodStockPage />} />
              <Route path="/hospital/profile" element={<HospitalProfilePage />} />
            </Route>
          </Route>
          <Route element={<ProtectedRoute allowedRoles={["technician"]} />}>
            <Route element={<DashboardLayout />}>
              <Route path="/technician/dashboard" element={<TechnicianDashboardPage />} />
              <Route path="/technician/donations" element={<PrecheckDonationPage />} />
              <Route path="/technician/units" element={<BloodUnitsPage />} />
              <Route path="/technician/issues" element={<IssueUnitsPage />} />
              <Route path="/technician/deferrals" element={<DeferralsPage />} />
            </Route>
          </Route>
          <Route path="*" element={<Navigate to="/login" replace />} />
        </Routes>
      </AuthProvider>
    </BrowserRouter>
  );
}
