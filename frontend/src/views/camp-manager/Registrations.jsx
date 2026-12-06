import { Button, Stack } from '@mui/material'
import { useState } from 'react'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { camps } from '../../services/bbms.service.js'

/** Minimum donor contact data for camp operations (PRD §7.2). */
export default function Registrations() {
  const list = useApi(() => camps.list({ status: 'Published' }))
  const [campId, setCampId] = useState('')
  const regs = useApi(() => (campId ? camps.registrations(campId) : Promise.resolve([])), [campId])
  const m = useMutation()
  const mark = async (r, status) => {
    if (await m.run(() => camps.markAttendance(campId, r.id, status))) regs.reload()
  }
  return (
    <>
      <PageHeader title="Registrations" />
      <Stack sx={{ maxWidth: 420, mb: 4 }}>
        <FormField name="camp" label="Published camp" value={campId} onChange={(_, v) => setCampId(v)}
          options={(list.data || []).map((c) => ({ value: c.id, label: c.name }))} />
      </Stack>
      <ErrorAlert error={regs.error || m.error} />
      {campId && (
        <DataTable rows={regs.data} empty="No preregistrations for this camp."
          columns={[
            { key: 'donor', label: 'Donor', render: (r) => r.donor.display_name },
            { key: 'g', label: 'Group', render: (r) => r.donor.blood_group || '—' },
            { key: 'phone', label: 'Contact', render: (r) => r.donor.phone || '—' },
            { key: 'status', label: 'Status', render: (r) => <StatusBadge status={r.status} /> },
            {
              key: 'a', label: 'Attendance', render: (r) => r.status === 'Registered' && (
                <Stack direction="row" spacing={1}>
                  <Button size="small" variant="outlined" onClick={() => mark(r, 'Attended')}>Attended</Button>
                  <Button size="small" onClick={() => mark(r, 'NoShow')}>No-show</Button>
                </Stack>
              ),
            },
          ]} />
      )}
    </>
  )
}
