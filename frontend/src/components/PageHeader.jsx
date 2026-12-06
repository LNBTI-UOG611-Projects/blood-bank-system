import { Box, Stack, Typography } from '@mui/material'
import { formatDateTime } from '../utils/time.js'

export default function PageHeader({ title, subtitle, actions, updatedAt }) {
  return (
    <Stack direction={{ xs: 'column', sm: 'row' }} spacing={2} sx={{ mb: 5, justifyContent: 'space-between', alignItems: { sm: 'flex-end' } }}>
      <Box>
        <Typography variant="h1" component="h1">{title}</Typography>
        {subtitle && <Typography color="text.secondary" sx={{ mt: 1 }}>{subtitle}</Typography>}
        {updatedAt && (
          <Typography variant="caption" color="text.secondary">Last updated {formatDateTime(updatedAt)} (Asia/Colombo)</Typography>
        )}
      </Box>
      {actions && <Stack direction="row" spacing={2}>{actions}</Stack>}
    </Stack>
  )
}
