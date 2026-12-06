import { Navigate, Route, Routes } from 'react-router-dom'
import Loading from '../components/Loading.jsx'
import { useAuth } from '../controllers/useAuth.js'
import MainLayout from '../layouts/MainLayout.jsx'
import { ROLE_HOME } from '../utils/roles.js'
import AdminDashboard from '../views/admin/AdminDashboard.jsx'
import AuditLog from '../views/admin/AuditLog.jsx'
import Institutions from '../views/admin/Institutions.jsx'
import RuleSettings from '../views/admin/RuleSettings.jsx'
import Users from '../views/admin/Users.jsx'
import ForgotPasswordPage from '../views/auth/ForgotPasswordPage.jsx'
import LoginPage from '../views/auth/LoginPage.jsx'
import NotFoundPage from '../views/auth/NotFoundPage.jsx'
import RegisterDonorPage from '../views/auth/RegisterDonorPage.jsx'
import RegisterSponsorPage from '../views/auth/RegisterSponsorPage.jsx'
import CampManagerDashboard from '../views/camp-manager/CampManagerDashboard.jsx'
import CampNotices from '../views/camp-manager/CampNotices.jsx'
import CampSponsors from '../views/camp-manager/CampSponsors.jsx'
import PlanCamps from '../views/camp-manager/PlanCamps.jsx'
import Registrations from '../views/camp-manager/Registrations.jsx'
import DonorCamps from '../views/donor/DonorCamps.jsx'
import DonorDashboard from '../views/donor/DonorDashboard.jsx'
import DonorHistory from '../views/donor/DonorHistory.jsx'
import DonorProfile from '../views/donor/DonorProfile.jsx'
import HospitalDashboard from '../views/hospital/HospitalDashboard.jsx'
import HospitalStock from '../views/hospital/HospitalStock.jsx'
import NewRequest from '../views/hospital/NewRequest.jsx'
import TrackRequests from '../views/hospital/TrackRequests.jsx'
import Inventory from '../views/manager/Inventory.jsx'
import ManagerDashboard from '../views/manager/ManagerDashboard.jsx'
import ApproveCamps from '../views/moic/ApproveCamps.jsx'
import CallupCampaigns from '../views/moic/CallupCampaigns.jsx'
import CandidateDonors from '../views/moic/CandidateDonors.jsx'
import DonorRecords from '../views/moic/DonorRecords.jsx'
import MoicDashboard from '../views/moic/MoicDashboard.jsx'
import RequestQueue from '../views/shared/RequestQueue.jsx'
import SponsorCamps from '../views/sponsor/SponsorCamps.jsx'
import SponsorDashboard from '../views/sponsor/SponsorDashboard.jsx'
import SponsorOffers from '../views/sponsor/SponsorOffers.jsx'
import SponsorProfile from '../views/sponsor/SponsorProfile.jsx'
import BloodUnits from '../views/technician/BloodUnits.jsx'
import Deferrals from '../views/technician/Deferrals.jsx'
import DonationScreening from '../views/technician/DonationScreening.jsx'
import IssueUnits from '../views/technician/IssueUnits.jsx'
import TechnicianDashboard from '../views/technician/TechnicianDashboard.jsx'
import ProtectedRoute from './ProtectedRoute.jsx'

function Home() {
  const { user, loading } = useAuth()
  if (loading) return <Loading />
  return <Navigate to={user ? ROLE_HOME[user.role] : '/login'} replace />
}

// One area per role. Each area is guarded client-side for convenience; Rails
// enforces the same boundary on every API call.
const AREAS = [
  ['donor', '/donor', [['', DonorDashboard], ['camps', DonorCamps], ['history', DonorHistory], ['profile', DonorProfile]]],
  ['sponsor', '/sponsor', [['', SponsorDashboard], ['camps', SponsorCamps], ['offers', SponsorOffers], ['profile', SponsorProfile]]],
  ['hospital_requester', '/hospital', [['', HospitalDashboard], ['requests/new', NewRequest], ['requests', TrackRequests], ['stock', HospitalStock]]],
  ['technician', '/technician', [['', TechnicianDashboard], ['donations', DonationScreening], ['units', BloodUnits], ['queue', RequestQueue], ['issues', IssueUnits], ['deferrals', Deferrals]]],
  ['medical_officer', '/moic', [['', MoicDashboard], ['donors', DonorRecords], ['candidates', CandidateDonors], ['campaigns', CallupCampaigns], ['camps', ApproveCamps]]],
  ['camp_manager', '/camp-manager', [['', CampManagerDashboard], ['camps', PlanCamps], ['registrations', Registrations], ['notices', CampNotices], ['sponsors', CampSponsors]]],
  ['bank_manager', '/manager', [['', ManagerDashboard], ['inventory', Inventory], ['requests', () => <RequestQueue title="Hospital requests" />], ['camps', () => <PlanCamps title="Camps" />]]],
  ['admin', '/admin', [['', AdminDashboard], ['users', Users], ['institutions', Institutions], ['rules', RuleSettings], ['audit', AuditLog]]],
]

export default function AppRoutes() {
  return (
    <Routes>
      <Route path="/" element={<Home />} />
      <Route path="/login" element={<LoginPage />} />
      <Route path="/forgot-password" element={<ForgotPasswordPage />} />
      <Route path="/register/donor" element={<RegisterDonorPage />} />
      <Route path="/register/sponsor" element={<RegisterSponsorPage />} />
      {AREAS.map(([role, base, pages]) => (
        <Route key={role} element={<ProtectedRoute role={role} />}>
          <Route path={base} element={<MainLayout />}>
            {pages.map(([path, Page]) => (
              path === '' ? <Route key="index" index element={<Page />} /> : <Route key={path} path={path} element={<Page />} />
            ))}
          </Route>
        </Route>
      ))}
      <Route element={<ProtectedRoute />}>
        <Route element={<MainLayout />}>
          <Route path="*" element={<NotFoundPage />} />
        </Route>
      </Route>
    </Routes>
  )
}
