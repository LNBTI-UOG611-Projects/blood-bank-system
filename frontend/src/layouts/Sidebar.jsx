import { Box, Drawer, List, ListItemButton, ListItemText, Typography } from '@mui/material'
import { NavLink } from 'react-router-dom'
import { tokens } from '../theme/theme.js'
import { NAVIGATION } from '../utils/navigation.js'
import { ROLE_LABELS } from '../utils/roles.js'

export const SIDEBAR_WIDTH = 248

function NavList({ role, onNavigate }) {
  const items = NAVIGATION[role] || []
  return (
    <Box component="nav" aria-label={`${ROLE_LABELS[role]} navigation`} sx={{ p: 3 }}>
      <Typography variant="h3" sx={{ color: tokens.primary, px: 2, py: 3 }}>BBMS</Typography>
      <Typography variant="caption" color="text.secondary" sx={{ px: 2 }}>{ROLE_LABELS[role]}</Typography>
      <List sx={{ mt: 2 }}>
        {items.map((item) => (
          <ListItemButton
            key={item.to}
            component={NavLink}
            to={item.to}
            end
            onClick={onNavigate}
            sx={{
              borderRadius: 2, mb: 1, minHeight: 44,
              '&.active': { bgcolor: tokens.primarySoft, color: tokens.primary, fontWeight: 600 },
            }}
          >
            <ListItemText primary={item.label} slotProps={{ primary: { fontSize: 14 } }} />
          </ListItemButton>
        ))}
      </List>
    </Box>
  )
}

/** Fixed on desktop, drawer on tablet/mobile (EXPERIENCE.md Responsive). */
export default function Sidebar({ role, mobileOpen, onClose }) {
  return (
    <>
      <Drawer
        variant="temporary"
        open={mobileOpen}
        onClose={onClose}
        sx={{ display: { xs: 'block', md: 'none' }, '& .MuiDrawer-paper': { width: SIDEBAR_WIDTH } }}
      >
        <NavList role={role} onNavigate={onClose} />
      </Drawer>
      <Drawer
        variant="permanent"
        open
        sx={{ display: { xs: 'none', md: 'block' }, '& .MuiDrawer-paper': { width: SIDEBAR_WIDTH, borderRight: `1px solid ${tokens.border}` } }}
      >
        <NavList role={role} />
      </Drawer>
    </>
  )
}
