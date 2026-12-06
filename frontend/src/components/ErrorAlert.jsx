import { Alert, AlertTitle } from '@mui/material'

const TITLES = {
  HARD_BLOCK: 'Blocked by a safety rule',
  CONFLICT: 'This record changed',
  ILLEGAL_TRANSITION: 'Action not allowed in this state',
  FORBIDDEN: 'Access denied',
  NOT_FOUND: 'Not found',
  NO_ACTIVE_RULE_SET: 'No active synthetic rule set',
  QUANTITY_INVARIANT: 'Quantity limit',
  SELF_CONFIRMATION: 'A second technician is required',
  NETWORK: 'Network problem',
}

/** Explicit, never success-shaped failure message (PRD §7.3). */
export default function ErrorAlert({ error, onRetry }) {
  if (!error) return null
  return (
    <Alert severity="error" role="alert" sx={{ mt: 2 }} action={onRetry && <button type="button" onClick={onRetry}>Refresh</button>}>
      <AlertTitle>{TITLES[error.code] || 'Could not complete the action'}</AlertTitle>
      {error.message}
      {error.code === 'CONFLICT' && ' Refresh to see the current state.'}
    </Alert>
  )
}
