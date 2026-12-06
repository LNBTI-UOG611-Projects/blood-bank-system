import { Navigate, Outlet, useLocation } from 'react-router-dom'
import Loading from '../components/Loading.jsx'
import { useAuth } from '../controllers/useAuth.js'
import { ROLE_HOME } from '../utils/roles.js'

/**
 * Client-side routing guard for convenience only. The Rails API enforces role
 * and institution scope on every request (FR-03).
 */
export default function ProtectedRoute({ role }) {
  const { user, loading } = useAuth()
  const location = useLocation()
  if (loading) return <Loading />
  if (!user) return <Navigate to="/login" replace state={{ from: location }} />
  if (role && user.role !== role) return <Navigate to={ROLE_HOME[user.role]} replace />
  return <Outlet />
}
