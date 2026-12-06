import { Alert } from '@mui/material'

/** Universal marker required by EXPERIENCE.md gap #8. */
export default function SyntheticBanner() {
  return (
    <Alert severity="info" icon={false} sx={{ borderRadius: 0, py: 0, justifyContent: 'center', fontSize: 12 }}>
      Synthetic data — prototype only. Not for real donors, patients, blood or SMS.
    </Alert>
  )
}
