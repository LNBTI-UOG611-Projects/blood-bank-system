import { Box, Paper, Typography } from '@mui/material'
import SyntheticBanner from '../../components/SyntheticBanner.jsx'
import { tokens } from '../../theme/theme.js'

export default function AuthCard({ title, children }) {
  return (
    <Box sx={{ minHeight: '100vh', bgcolor: 'background.default' }}>
      <SyntheticBanner />
      <Box sx={{ display: 'grid', placeItems: 'center', p: 4, minHeight: 'calc(100vh - 40px)' }}>
        <Paper component="main" sx={{ p: { xs: 5, sm: 8 }, width: '100%', maxWidth: 440, borderRadius: 3 }}>
          <Typography variant="h3" sx={{ color: tokens.primary }}>BBMS</Typography>
          <Typography variant="h1" sx={{ mt: 2, mb: 5 }}>{title}</Typography>
          {children}
        </Paper>
      </Box>
    </Box>
  )
}
