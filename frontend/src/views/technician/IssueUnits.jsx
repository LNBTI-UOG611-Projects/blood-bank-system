import { Alert, Button } from '@mui/material'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import Notice from '../../components/Notice.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { useAuth } from '../../controllers/useAuth.js'
import { issues } from '../../services/bbms.service.js'
import { formatDateTime } from '../../utils/time.js'

/** FR-32: second-technician confirmation queue. Self-confirmation is blocked. */
export default function IssueUnits() {
  const { user } = useAuth()
  const list = useApi(() => issues.list())
  const m = useMutation()
  const confirm = async (id) => {
    if (await m.run(() => issues.confirm(id), 'Issue confirmed. The unit is now Issued (prototype record only).')) list.reload()
  }
  return (
    <>
      <PageHeader title="Issue units" subtitle="Issues are initiated from a request's reservations. A different technician confirms here." updatedAt={list.loadedAt} />
      <Alert severity="warning" sx={{ mb: 4 }}>Prototype issue only — no real blood is released. Every hard check runs again at confirmation.</Alert>
      <ErrorAlert error={list.error || m.error} onRetry={list.reload} />
      <Notice message={m.notice} />
      <DataTable rows={list.data} empty="No issues are waiting for confirmation."
        columns={[
          { key: 'request', label: 'Request', render: (i) => `#${i.request_id}` },
          { key: 'unit', label: 'Unit', render: (i) => `${i.unit.unit_code} · ${i.unit.blood_group}` },
          { key: 'exp', label: 'Unit expires', render: (i) => formatDateTime(i.unit.expires_at) },
          { key: 'by', label: 'Initiated by', render: (i) => i.initiated_by.name },
          { key: 'state', label: 'State', render: (i) => <StatusBadge status={i.state} /> },
          {
            key: 'a', label: '', render: (i) => i.initiated_by.id === user.id
              ? 'You initiated this — another technician must confirm'
              : <Button size="small" variant="contained" disabled={m.busy} onClick={() => confirm(i.id)}>Confirm issue</Button>,
          },
        ]} />
    </>
  )
}
