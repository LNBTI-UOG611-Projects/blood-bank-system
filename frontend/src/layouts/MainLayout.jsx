import { Box } from '@mui/material'
import { useState } from 'react'
import { Outlet } from 'react-router-dom'
import SyntheticBanner from '../components/SyntheticBanner.jsx'
import { useAuth } from '../controllers/useAuth.js'
import Navbar from './Navbar.jsx'
import Sidebar, { SIDEBAR_WIDTH } from './Sidebar.jsx'

export default function MainLayout() {
  const { user } = useAuth()
  const [open, setOpen] = useState(false)
  return (
    <Box sx={{ minHeight: '100vh', bgcolor: 'background.default' }}>
      <Sidebar role={user.role} mobileOpen={open} onClose={() => setOpen(false)} />
      <Navbar onMenu={() => setOpen(true)} />
      <Box component="main" id="main" sx={{ ml: { md: `${SIDEBAR_WIDTH}px` } }}>
        <SyntheticBanner />
        <Box sx={{ p: { xs: 4, md: 6 }, maxWidth: 1280 }}>
          <Outlet />
        </Box>
      </Box>
    </Box>
  )
}
