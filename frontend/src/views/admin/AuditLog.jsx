import { Button, Stack } from '@mui/material'
import { useState } from 'react'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi } from '../../controllers/useApi.js'
import { admin } from '../../services/bbms.service.js'
import { formatDateTime } from '../../utils/time.js'

/** FR-43: read-only; this view itself is recorded as an audit event. */
export default function AuditLog() {
  const [filter, setFilter] = useState({ page: 1 })
  const list = useApi(() => admin.audit(filter), [filter.page, filter.outcome, filter.entity, filter.action_name])
  const set = (k, v) => setFilter((f) => ({ ...f, [k]: v, page: 1 }))
  return (
    <>
      <PageHeader title="Audit log" subtitle="Read-only. Viewing this log is itself audited." />
      <Stack direction={{ xs: 'column', md: 'row' }} spacing={2} sx={{ mb: 4 }}>
        <FormField name="action_name" label="Action (e.g. issue.confirmed)" value={filter.action_name} onChange={set} />
        <FormField name="entity" label="Entity (e.g. BloodUnit)" value={filter.entity} onChange={set} />
        <FormField name="outcome" label="Outcome" value={filter.outcome} onChange={set} options={[{ value: '', label: 'All' }, 'success', 'denied']} />
      </Stack>
      <ErrorAlert error={list.error} />
      <DataTable rows={list.data?.events}
        columns={[
          { key: 'created_at', label: 'Time', render: (e) => formatDateTime(e.created_at) },
          { key: 'actor', label: 'Actor', render: (e) => (e.actor ? `${e.actor.name} (${e.actor_role})` : 'System') },
          { key: 'action', label: 'Action' },
          { key: 'entity', label: 'Record', render: (e) => (e.auditable_type ? `${e.auditable_type} #${e.auditable_id}` : '—') },
          { key: 'outcome', label: 'Outcome', render: (e) => <StatusBadge status={e.outcome === 'success' ? 'Confirmed' : 'denied'} label={e.outcome} /> },
          { key: 'reason', label: 'Reason', render: (e) => e.reason || '—' },
          { key: 'changeset', label: 'Changes', render: (e) => (Object.keys(e.changeset).length ? <code style={{ fontSize: 11 }}>{JSON.stringify(e.changeset)}</code> : '—') },
        ]} />
      <Stack direction="row" spacing={2} sx={{ mt: 3 }}>
        <Button disabled={filter.page <= 1} onClick={() => setFilter((f) => ({ ...f, page: f.page - 1 }))}>Previous</Button>
        <Button disabled={(list.data?.events?.length || 0) < 50} onClick={() => setFilter((f) => ({ ...f, page: f.page + 1 }))}>Next</Button>
      </Stack>
    </>
  )
}
