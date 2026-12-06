import { Alert, Box, Button, Checkbox, Paper, Stack, Typography } from '@mui/material'
import { useState } from 'react'
import ConfirmDialog from '../../components/ConfirmDialog.jsx'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import Notice from '../../components/Notice.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { useAuth } from '../../controllers/useAuth.js'
import { issues, requests, reservations } from '../../services/bbms.service.js'
import { formatDateTime, minutesUntil } from '../../utils/time.js'
import { COMPONENT_LABELS } from '../../utils/vocabulary.js'

const RESERVABLE = ['UnderReview', 'WaitingForStock', 'PartiallyReserved']

/**
 * Staff request detail (technician + bank manager). Shows quantities, lifecycle,
 * reservations with expiry countdown, FEFO candidates for human selection, and
 * the actions each role may take (FR-19–FR-33).
 */
export default function RequestDetailPanel({ requestId, onChanged }) {
  const { user } = useAuth()
  const isTech = user.role === 'technician'
  const isManager = user.role === 'bank_manager'
  const detail = useApi(() => requests.show(requestId), [requestId])
  const [selected, setSelected] = useState([])
  const [showCandidates, setShowCandidates] = useState(false)
  const candidates = useApi(() => (showCandidates ? requests.candidates(requestId) : Promise.resolve(null)), [showCandidates, requestId])
  const [dialog, setDialog] = useState(null)
  const [urgency, setUrgency] = useState('High')
  const m = useMutation()
  const r = detail.data

  const refresh = () => {
    detail.reload()
    if (showCandidates) candidates.reload()
    onChanged?.()
  }
  const act = async (fn, msg) => {
    if (await m.run(fn, msg)) {
      setSelected([])
      setShowCandidates(false)
      refresh()
    }
  }

  if (!r) return <ErrorAlert error={detail.error} />

  return (
    <Paper sx={{ p: 5 }}>
      <Stack direction="row" spacing={2} sx={{ alignItems: 'center', flexWrap: 'wrap', mb: 3 }}>
        <Typography variant="h2">Request #{r.id}</Typography>
        <StatusBadge status={r.urgency} />
        <StatusBadge status={r.state} />
      </Stack>
      <Typography sx={{ mb: 1 }}>
        {r.blood_group} {COMPONENT_LABELS[r.component]} · {r.hospital.name}
      </Typography>
      <Typography variant="body2" color="text.secondary">
        Requested {r.quantity_requested} · Reserved {r.active_reserved} · Issued {r.quantity_issued} · Remaining {r.remaining}
      </Typography>
      <Typography variant="caption" color="text.secondary" component="p">
        Submitted {formatDateTime(r.submitted_at)} · In current tier since {formatDateTime(r.tier_entered_at)}
        {r.reference_code && ` · Ref ${r.reference_code}`}
      </Typography>
      {r.note && <Typography variant="body2" sx={{ mt: 2 }}>Note: {r.note}</Typography>}

      <Stack direction="row" spacing={2} sx={{ mt: 4, flexWrap: 'wrap', gap: 2 }}>
        {isTech && r.state === 'Submitted' && <Button variant="contained" onClick={() => act(() => requests.action(r.id, 'review'), 'Review started.')}>Begin review</Button>}
        {isTech && RESERVABLE.includes(r.state) && r.remaining > 0 && (
          <Button variant="outlined" onClick={() => setShowCandidates((s) => !s)}>{showCandidates ? 'Hide candidates' : 'Select candidate units'}</Button>
        )}
        {['Submitted', 'UnderReview', 'WaitingForStock'].includes(r.state) && <Button color="error" onClick={() => setDialog('reject')}>Reject</Button>}
        {r.state === 'CancellationRequested' && <Button color="error" variant="outlined" onClick={() => setDialog('close')}>Close cancelled request</Button>}
        {isManager && !['Cancelled', 'Rejected', 'Fulfilled', 'ClosedPartiallyFulfilled'].includes(r.state) && (
          <Button variant="outlined" onClick={() => { setUrgency(r.urgency === 'High' ? 'Standard' : 'High'); setDialog('priority') }}>Change priority</Button>
        )}
      </Stack>

      <ErrorAlert error={m.error} onRetry={refresh} />
      <Notice message={m.notice} />

      {showCandidates && candidates.data && (
        <Box sx={{ mt: 4 }}>
          <Alert severity="info" sx={{ mb: 2 }}>
            Candidate units in FEFO order (earliest expiry first). {candidates.data.note} Remaining: {candidates.data.remaining}.
          </Alert>
          <DataTable rows={candidates.data.units} empty="No available units match. The request stays in the queue."
            columns={[
              {
                key: 'sel', label: 'Select', render: (u) => (
                  <Checkbox
                    slotProps={{ input: { 'aria-label': `Select unit ${u.unit_code}` } }}
                    checked={selected.includes(u.id)}
                    onChange={(e) => setSelected((s) => (e.target.checked ? [...s, u.id] : s.filter((x) => x !== u.id)))}
                  />
                ),
              },
              { key: 'unit_code', label: 'Unit' },
              { key: 'expires_at', label: 'Expires', render: (u) => formatDateTime(u.expires_at) },
              { key: 'screening_status', label: 'Screening', render: (u) => <StatusBadge status={u.screening_status} /> },
              { key: 'location', label: 'Location' },
            ]} />
          <Button sx={{ mt: 3 }} variant="contained" disabled={!selected.length || m.busy}
            onClick={() => act(() => requests.action(r.id, 'reserve', { unit_ids: selected }), `${selected.length} unit(s) reserved.`)}>
            Reserve {selected.length || ''} selected
          </Button>
        </Box>
      )}

      {r.reservations?.length > 0 && (
        <Box sx={{ mt: 5 }}>
          <Typography variant="h3" sx={{ mb: 2 }}>Reservations</Typography>
          <DataTable rows={r.reservations}
            columns={[
              { key: 'unit', label: 'Unit', render: (x) => x.unit.unit_code },
              { key: 'state', label: 'Reservation', render: (x) => <StatusBadge status={x.state} /> },
              {
                key: 'exp', label: 'Reservation expiry', render: (x) => x.state === 'Active'
                  ? `Expires in ${Math.max(0, minutesUntil(x.expires_at))} min`
                  : x.release_reason || '—',
              },
              {
                key: 'issue', label: 'Issue', render: (x) => x.issue
                  ? <><StatusBadge status={x.issue.state} /> <Typography variant="caption">by {x.issue.initiated_by.name}{x.issue.confirmed_by && `, confirmed by ${x.issue.confirmed_by.name}`}</Typography></>
                  : '—',
              },
              {
                key: 'a', label: '', render: (x) => x.state === 'Active' && (
                  <Stack direction="row" spacing={1}>
                    {isTech && !x.issue && <Button size="small" variant="outlined" onClick={() => act(() => issues.initiate(x.id), 'Issue initiated. A different technician must confirm.')}>Initiate issue</Button>}
                    {isTech && x.issue?.state === 'PendingConfirmation' && x.issue.initiated_by.id !== user.id && (
                      <Button size="small" variant="contained" onClick={() => act(() => issues.confirm(x.issue.id), 'Issue confirmed (prototype record only).')}>Confirm issue</Button>
                    )}
                    <Button size="small" color="error" onClick={() => setDialog({ release: x })}>Release</Button>
                  </Stack>
                ),
              },
            ]} />
        </Box>
      )}

      <ConfirmDialog open={dialog === 'reject'} title="Reject request?" consequence="Rejected is final. The hospital sees the reason." requireReason destructive confirmLabel="Reject"
        onClose={() => setDialog(null)} onConfirm={async (reason) => { await requests.action(r.id, 'reject', { reason }); refresh() }} />
      <ConfirmDialog open={dialog === 'close'} title="Close cancelled request?" requireReason destructive confirmLabel="Close request"
        consequence="Valid unissued reservations are released. Issued units are kept; the request closes as Cancelled or Closed partially fulfilled."
        onClose={() => setDialog(null)} onConfirm={async (reason) => { await requests.action(r.id, 'cancel', { reason }); refresh() }} />
      <ConfirmDialog open={Boolean(dialog?.release)} title="Release reservation?" requireReason confirmLabel="Release"
        consequence="The unit returns to Available only if it is still unexpired and Passed. The request keeps its queue position."
        onClose={() => setDialog(null)} onConfirm={async (reason) => { await reservations.release(dialog.release.id, reason); refresh() }} />
      <ConfirmDialog open={dialog === 'priority'} title={`Change urgency to ${urgency}?`} requireReason confirmLabel="Change priority"
        consequence={`The request moves to the end of the ${urgency} tier. This is audited with your reason.`}
        onClose={() => setDialog(null)}
        onConfirm={async (reason) => { await requests.action(r.id, 'priority', { urgency, reason }); refresh() }} />
    </Paper>
  )
}
