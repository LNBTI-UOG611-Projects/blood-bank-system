import { Paper, Typography } from '@mui/material'

export default function StatCard({ label, value, hint }) {
  return (
    <Paper sx={{ p: 4, borderRadius: 3, height: '100%' }}>
      <Typography variant="caption" color="text.secondary" component="p">{label}</Typography>
      <Typography sx={{ fontSize: 28, fontWeight: 700, mt: 1 }}>{value ?? '—'}</Typography>
      {hint && <Typography variant="caption" color="text.secondary">{hint}</Typography>}
    </Paper>
  )
}
