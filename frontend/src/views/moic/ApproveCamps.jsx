import { Button, Stack } from '@mui/material'
import { useState } from 'react'
import ConfirmDialog from '../../components/ConfirmDialog.jsx'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi } from '../../controllers/useApi.js'
import { camps } from '../../services/bbms.service.js'
import { formatDateTime } from '../../utils/time.js'

/** FR-09: approve publication or reject back to Draft with a reason. */
export default function ApproveCamps() {
  const list = useApi(() => camps.list({ status: 'PendingApproval' }))
  const [dialog, setDialog] = useState(null)
  return (
    <>
      <PageHeader title="Approve camps" subtitle="Approval publishes the camp to donors and sponsors." />
      <ErrorAlert error={list.error} />
      <DataTable rows={list.data} empty="No camps are waiting for approval."
        columns={[
          { key: 'name', label: 'Camp' },
          { key: 'starts_at', label: 'Starts', render: (c) => formatDateTime(c.starts_at) },
          { key: 'location', label: 'Location' },
          { key: 'capacity', label: 'Capacity', render: (c) => c.capacity || 'Open' },
          { key: 'status', label: 'Status', render: (c) => <StatusBadge status={c.status} /> },
          {
            key: 'a', label: '', render: (c) => (
              <Stack direction="row" spacing={1}>
                <Button size="small" variant="contained" onClick={() => setDialog({ camp: c, action: 'approve' })}>Approve</Button>
                <Button size="small" color="error" onClick={() => setDialog({ camp: c, action: 'reject' })}>Reject</Button>
              </Stack>
            ),
          },
        ]} />
      {dialog && (
        <ConfirmDialog open
          title={dialog.action === 'approve' ? `Approve and publish “${dialog.camp.name}”?` : `Reject “${dialog.camp.name}”?`}
          consequence={dialog.action === 'approve' ? 'The camp becomes visible to donors and sponsors.' : 'The camp returns to Draft. The camp manager sees your reason.'}
          requireReason={dialog.action === 'reject'} destructive={dialog.action === 'reject'}
          confirmLabel={dialog.action === 'approve' ? 'Approve' : 'Reject'}
          onClose={() => setDialog(null)}
          onConfirm={async (reason) => { await camps.action(dialog.camp.id, dialog.action, { reason }); list.reload() }} />
      )}
    </>
  )
}
