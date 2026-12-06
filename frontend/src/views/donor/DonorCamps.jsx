import { Button } from '@mui/material'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import Notice from '../../components/Notice.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { camps, me } from '../../services/bbms.service.js'
import { formatDateTime } from '../../utils/time.js'

export default function DonorCamps() {
  const list = useApi(() => camps.list())
  const regs = useApi(() => me.registrations())
  const m = useMutation()
  const registered = new Map((regs.data || []).map((r) => [r.camp.id, r.status]))

  const register = async (id) => {
    if (await m.run(() => camps.register(id), 'You are preregistered for this camp.')) regs.reload()
  }
  const cancel = async (id) => {
    await m.run(() => camps.unregister(id), 'Preregistration cancelled.')
    regs.reload()
  }

  return (
    <>
      <PageHeader title="Upcoming camps" subtitle="Published camps only." />
      <ErrorAlert error={list.error || m.error} />
      <Notice message={m.notice} />
      <DataTable
        rows={list.data}
        columns={[
          { key: 'name', label: 'Camp' },
          { key: 'starts_at', label: 'Starts', render: (c) => formatDateTime(c.starts_at) },
          { key: 'location', label: 'Location' },
          { key: 'cap', label: 'Places', render: (c) => (c.capacity ? `${c.registered_count}/${c.capacity}` : 'Open') },
          {
            key: 'action', label: 'Preregistration', render: (c) =>
              registered.get(c.id) === 'Registered'
                ? <><StatusBadge status="Registered" /> <Button size="small" onClick={() => cancel(c.id)}>Cancel</Button></>
                : <Button size="small" variant="outlined" disabled={m.busy} onClick={() => register(c.id)}>Preregister</Button>,
          },
        ]}
      />
    </>
  )
}
