import { Button, Dialog, DialogActions, DialogContent, DialogTitle, Stack } from '@mui/material'
import { useState } from 'react'
import ConfirmDialog from '../../components/ConfirmDialog.jsx'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import Notice from '../../components/Notice.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { useAuth } from '../../controllers/useAuth.js'
import { camps } from '../../services/bbms.service.js'
import { formatDateTime, toLocalInput } from '../../utils/time.js'

/** FR-08/FR-09: Draft → PendingApproval → Published → Completed | Cancelled. */
export default function PlanCamps({ title = 'Plan camps' }) {
  const { user } = useAuth()
  const canEdit = user.role === 'camp_manager'
  const list = useApi(() => camps.list())
  const m = useMutation()
  const [editing, setEditing] = useState(null)
  const [dialog, setDialog] = useState(null)
  const set = (k, v) => setEditing((c) => ({ ...c, [k]: v }))

  const save = async () => {
    const { id, name, starts_at, ends_at, location, organizer_contact, capacity } = editing
    const body = { name, starts_at, ends_at, location, organizer_contact, capacity: capacity || null }
    const ok = await m.run(() => (id ? camps.update(id, body) : camps.create(body)),
      id && editing.status === 'Published' ? 'Saved. Material changes send the camp back for approval.' : 'Camp saved.')
    if (ok) { setEditing(null); list.reload() }
  }
  const act = async (c, action, body) => {
    if (await m.run(() => camps.action(c.id, action, body), 'Camp updated.')) list.reload()
  }
  const fresh = () => {
    const start = new Date(Date.now() + 7 * 864e5)
    start.setHours(9, 0, 0, 0)
    const end = new Date(start.getTime() + 6 * 36e5)
    setEditing({ starts_at: toLocalInput(start), ends_at: toLocalInput(end) })
  }

  return (
    <>
      <PageHeader title={title} actions={canEdit && <Button variant="contained" onClick={fresh}>New camp</Button>} />
      <ErrorAlert error={list.error || m.error} />
      <Notice message={m.notice} />
      <DataTable rows={list.data}
        columns={[
          { key: 'name', label: 'Camp' },
          { key: 'starts_at', label: 'Starts', render: (c) => formatDateTime(c.starts_at) },
          { key: 'location', label: 'Location' },
          { key: 'reg', label: 'Registered', render: (c) => `${c.registered_count}${c.capacity ? `/${c.capacity}` : ''}` },
          { key: 'status', label: 'Status', render: (c) => <StatusBadge status={c.status} /> },
          { key: 'reason', label: 'Note', render: (c) => (c.status === 'Draft' && c.rejection_reason ? `Rejected: ${c.rejection_reason}` : c.cancellation_reason || '—') },
          {
            key: 'a', label: '', render: (c) => canEdit && (
              <Stack direction="row" spacing={1}>
                {['Draft', 'PendingApproval', 'Published'].includes(c.status) && (
                  <Button size="small" onClick={() => setEditing({ ...c, starts_at: toLocalInput(c.starts_at), ends_at: toLocalInput(c.ends_at) })}>Edit</Button>
                )}
                {c.status === 'Draft' && <Button size="small" variant="outlined" onClick={() => act(c, 'submit')}>Submit for approval</Button>}
                {c.status === 'Published' && <Button size="small" variant="outlined" onClick={() => setDialog({ camp: c, action: 'complete' })}>Record outcome</Button>}
                {!['Completed', 'Cancelled'].includes(c.status) && <Button size="small" color="error" onClick={() => setDialog({ camp: c, action: 'cancel' })}>Cancel</Button>}
              </Stack>
            ),
          },
        ]} />
      <Dialog open={Boolean(editing)} onClose={() => setEditing(null)} fullWidth maxWidth="sm" aria-labelledby="camp-title">
        <DialogTitle id="camp-title">{editing?.id ? 'Edit camp' : 'New camp (Draft)'}</DialogTitle>
        <DialogContent>
          {editing && (
            <Stack spacing={3} sx={{ mt: 1 }}>
              <FormField name="name" label="Camp name" value={editing.name} onChange={set} errors={m.error?.fields} />
              <FormField name="starts_at" label="Starts" type="datetime-local" value={editing.starts_at} onChange={set} errors={m.error?.fields} slotProps={{ inputLabel: { shrink: true } }} />
              <FormField name="ends_at" label="Ends" type="datetime-local" value={editing.ends_at} onChange={set} errors={m.error?.fields} slotProps={{ inputLabel: { shrink: true } }} />
              <FormField name="location" label="Location (synthetic)" value={editing.location} onChange={set} errors={m.error?.fields} />
              <FormField name="organizer_contact" label="Organiser contact" value={editing.organizer_contact} onChange={set} />
              <FormField name="capacity" label="Capacity (optional)" type="number" value={editing.capacity} onChange={set} errors={m.error?.fields} />
              <ErrorAlert error={m.error} />
            </Stack>
          )}
        </DialogContent>
        <DialogActions>
          <Button onClick={() => setEditing(null)} color="inherit">Cancel</Button>
          <Button variant="contained" onClick={save} disabled={m.busy}>Save</Button>
        </DialogActions>
      </Dialog>
      {dialog?.action === 'cancel' && (
        <ConfirmDialog open title={`Cancel “${dialog.camp.name}”?`} consequence="Cancelled is final. Notify registrants with a simulated camp notice."
          requireReason destructive confirmLabel="Cancel camp" onClose={() => setDialog(null)}
          onConfirm={async (reason) => { await camps.action(dialog.camp.id, 'cancel', { reason }); list.reload() }} />
      )}
      {dialog?.action === 'complete' && (
        <ConfirmDialog open title={`Record outcome for “${dialog.camp.name}”`} consequence="The camp moves to Completed. Describe the outcome below."
          requireReason confirmLabel="Complete camp" onClose={() => setDialog(null)}
          onConfirm={async (notes) => { await camps.action(dialog.camp.id, 'complete', { outcome_notes: notes }); list.reload() }} />
      )}
    </>
  )
}
