import { AppBar, Box, Button, IconButton, Toolbar, Typography } from '@mui/material'
import { useNavigate } from 'react-router-dom'
import { useAuth } from '../controllers/useAuth.js'
import { tokens } from '../theme/theme.js'
import { SIDEBAR_WIDTH } from './Sidebar.jsx'

export default function Navbar({ onMenu }) {
  const { user, logout } = useAuth()
  const navigate = useNavigate()

  const signOut = async () => {
    await logout()
    navigate('/login')
  }

  return (
    <AppBar
      position="sticky"
      color="inherit"
      elevation={0}
      sx={{ ml: { md: `${SIDEBAR_WIDTH}px` }, width: { md: `calc(100% - ${SIDEBAR_WIDTH}px)` }, borderBottom: `1px solid ${tokens.border}` }}
    >
      <Toolbar sx={{ gap: 2 }}>
        <IconButton edge="start" aria-label="Open navigation" onClick={onMenu} sx={{ display: { md: 'none' } }}>
          <span aria-hidden="true">☰</span>
        </IconButton>
        <Box sx={{ flexGrow: 1 }} />
        <Box sx={{ textAlign: 'right', display: { xs: 'none', sm: 'block' } }}>
          <Typography variant="body2" sx={{ fontWeight: 600 }}>{user?.full_name}</Typography>
          <Typography variant="caption" color="text.secondary">{user?.institution?.name || user?.email}</Typography>
        </Box>
        <Button variant="outlined" color="inherit" onClick={signOut}>Sign out</Button>
      </Toolbar>
    </AppBar>
  )
}
