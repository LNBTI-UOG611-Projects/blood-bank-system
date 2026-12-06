import { Button, Dialog, DialogActions, DialogContent, DialogContentText, DialogTitle, TextField } from '@mui/material'
import { useState } from 'react'
import ErrorAlert from './ErrorAlert.jsx'

/**
 * Confirmation for consequential actions: states the consequence, requires a
 * reason where mandated, and shows the server's error without closing
 * (EXPERIENCE.md Component Patterns).
 */
export default function ConfirmDialog({ open, title, consequence, confirmLabel = 'Confirm', requireReason = false, onConfirm, onClose, destructive = false }) {
  const [reason, setReason] = useState('')
  const [error, setError] = useState(null)
  const [busy, setBusy] = useState(false)

  const close = () => {
    setReason('')
    setError(null)
    onClose()
  }

  const submit = async () => {
    setBusy(true)
    setError(null)
    try {
      await onConfirm(reason)
      close()
    } catch (e) {
      setError(e)
    } finally {
      setBusy(false)
    }
  }

  return (
    <Dialog open={open} onClose={close} aria-labelledby="confirm-title" aria-describedby="confirm-desc" fullWidth maxWidth="xs">
      <DialogTitle id="confirm-title">{title}</DialogTitle>
      <DialogContent>
        <DialogContentText id="confirm-desc" sx={{ mb: 3 }}>{consequence}</DialogContentText>
        {requireReason && (
          <TextField label="Reason (required)" value={reason} onChange={(e) => setReason(e.target.value)} multiline minRows={2} autoFocus required />
        )}
        <ErrorAlert error={error} />
      </DialogContent>
      <DialogActions>
        <Button onClick={close} variant="outlined" color="inherit">Cancel</Button>
        <Button onClick={submit} variant="contained" color={destructive ? 'error' : 'primary'} disabled={busy || (requireReason && !reason.trim())}>
          {confirmLabel}
        </Button>
      </DialogActions>
    </Dialog>
  )
}
