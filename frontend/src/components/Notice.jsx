import { Alert } from '@mui/material'

/** Shown only after the server has committed the change. */
export default function Notice({ message }) {
  if (!message) return null
  return <Alert severity="success" role="status" sx={{ mt: 2 }}>{message}</Alert>
}
