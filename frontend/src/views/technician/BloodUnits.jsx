import { Button, Stack, Tooltip } from '@mui/material'
import { useState } from 'react'
import ConfirmDialog from '../../components/ConfirmDialog.jsx'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi } from '../../controllers/useApi.js'
import { useAuth } from '../../controllers/useAuth.js'
import { units } from '../../services/bbms.service.js'
import { BLOOD_GROUPS, COMPONENT_LABELS } from '../../utils/vocabulary.js'
import { formatDateTime } from '../../utils/time.js'

const STATES = ['PendingScreening', 'Available', 'Reserved', 'Issued', 'Quarantined', 'Discarded', 'Expired']

/** Unit list with only legal actions shown; hard blocks have no override (FR-17, FR-22). */
export default function BloodUnits({ title = 'Blood units' }) {
  const { user } = useAuth()
  const [filter, setFilter] = useState({})
  const list = useApi(() => units.list(filter), [filter.state, filter.blood_group])
  const [dialog, setDialog] = useState(null)
  const isTech = user.role === 'technician'

  const ACTIONS = {
    discard: { title: 'Discard unit?', consequence: 'Discarded is terminal. Any active reservation is cancelled.', label: 'Discard' },
    quarantine: { title: 'Quarantine unit?', consequence: 'The unit is blocked and any active reservation is invalidated.', label: 'Quarantine' },
    revalidate: { title: 'Request revalidation?', consequence: 'The unit returns to Pending screening. It cannot become Available until a Passed status is recorded.', label: 'Request revalidation' },
  }

  return (
    <>
      <PageHeader title={title} subtitle="Synthetic inventory. Blocked reasons are shown for every unavailable unit." updatedAt={list.loadedAt} />
      <Stack direction={{ xs: 'column', sm: 'row' }} spacing={2} sx={{ mb: 4, maxWidth: 600 }}>
        <FormField name="state" label="State" value={filter.state} onChange={(k, v) => setFilter((f) => ({ ...f, [k]: v }))} options={['', ...STATES].map((s) => ({ value: s, label: s || 'All' }))} />
        <FormField name="blood_group" label="Blood group" value={filter.blood_group} onChange={(k, v) => setFilter((f) => ({ ...f, [k]: v }))} options={['', ...BLOOD_GROUPS].map((s) => ({ value: s, label: s || 'All' }))} />
      </Stack>
      <ErrorAlert error={list.error} onRetry={list.reload} />
      <DataTable rows={list.data}
        columns={[
          { key: 'unit_code', label: 'Unit' },
          { key: 'g', label: 'Group / component', render: (u) => `${u.blood_group} ${COMPONENT_LABELS[u.component]}` },
          { key: 'state', label: 'State', render: (u) => <StatusBadge status={u.state} /> },
          { key: 'screening_status', label: 'Screening', render: (u) => <StatusBadge status={u.screening_status || 'Pending'} /> },
          { key: 'expires_at', label: 'Expires', render: (u) => formatDateTime(u.expires_at) },
          { key: 'why', label: 'Unavailable because', render: (u) => (u.state === 'Available' ? '—' : (u.block_reasons.join('; ') || u.state_reason || '—')) },
          {
            key: 'a', label: '', render: (u) => (
              <Stack direction="row" spacing={1}>
                {isTech && ['PendingScreening', 'Available', 'Reserved', 'Quarantined'].includes(u.state) && (
                  <Button size="small" color="error" onClick={() => setDialog({ unit: u, action: 'discard' })}>Discard</Button>
                )}
                {['PendingScreening', 'Available', 'Reserved'].includes(u.state) && (
                  <Button size="small" onClick={() => setDialog({ unit: u, action: 'quarantine' })}>Quarantine</Button>
                )}
                {isTech && u.state === 'Quarantined' && (
                  <Tooltip title="Returns to Pending screening, never directly to Available">
                    <Button size="small" onClick={() => setDialog({ unit: u, action: 'revalidate' })}>Revalidate</Button>
                  </Tooltip>
                )}
              </Stack>
            ),
          },
        ]} />
      {dialog && (
        <ConfirmDialog open title={`${ACTIONS[dialog.action].title} (${dialog.unit.unit_code})`} consequence={ACTIONS[dialog.action].consequence}
          confirmLabel={ACTIONS[dialog.action].label} requireReason destructive={dialog.action === 'discard'}
          onClose={() => setDialog(null)}
          onConfirm={async (reason) => { await units.action(dialog.unit.id, dialog.action, reason); list.reload() }} />
      )}
    </>
  )
}
