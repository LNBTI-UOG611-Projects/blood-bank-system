import { Button, Typography } from '@mui/material'
import { Link } from 'react-router-dom'

/** Generic denial: no protected record or institution value (EXPERIENCE.md Unauthorized). */
export default function NotFoundPage() {
  return (
    <>
      <Typography variant="h1" sx={{ mb: 2 }}>Page not available</Typography>
      <Typography color="text.secondary" sx={{ mb: 4 }}>This page does not exist or your account cannot open it.</Typography>
      <Button component={Link} to="/" variant="contained">Go to your dashboard</Button>
    </>
  )
}
