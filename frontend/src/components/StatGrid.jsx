import { Box } from '@mui/material'
import StatCard from './StatCard.jsx'

export default function StatGrid({ items }) {
  return (
    <Box sx={{ display: 'grid', gap: 4, gridTemplateColumns: { xs: '1fr 1fr', md: 'repeat(4, 1fr)' }, mb: 6 }}>
      {items.map((i) => <StatCard key={i.label} {...i} />)}
    </Box>
  )
}
