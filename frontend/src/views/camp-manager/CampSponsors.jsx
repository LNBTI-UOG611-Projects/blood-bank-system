import { Button, Stack } from '@mui/material'
import { useState } from 'react'
import ConfirmDialog from '../../components/ConfirmDialog.jsx'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import Notice from '../../components/Notice.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { offers } from '../../services/bbms.service.js'

/** PRD §5.4: Camp Manager accepts/declines and records fulfilment. No payments. */
export default function CampSponsors() {
  const list = useApi(() => offers.list())
  const m = useMutation()
  const [declining, setDeclining] = useState(null)
  const act = async (o, action) => {
    if (await m.run(() => offers.action(o.id, action), `Offer ${action === 'fulfil' ? 'fulfilled' : `${action}ed`}.`)) list.reload()
  }
  return (
    <>
      <PageHeader title="Sponsors" subtitle="Non-monetary support only." />
      <ErrorAlert error={list.error || m.error} />
      <Notice message={m.notice} />
      <DataTable rows={list.data} empty="No sponsorship offers for your camps."
        columns={[
          { key: 'sponsor', label: 'Sponsor', render: (o) => o.sponsor.name },
          { key: 'camp', label: 'Camp', render: (o) => o.camp.name },
          { key: 'description', label: 'Support' },
          { key: 'quantity_detail', label: 'Quantity' },
          { key: 'status', label: 'Status', render: (o) => <StatusBadge status={o.status} /> },
          {
            key: 'a', label: '', render: (o) => (
              <Stack direction="row" spacing={1}>
                {o.status === 'Proposed' && <Button size="small" variant="outlined" onClick={() => act(o, 'accept')}>Accept</Button>}
                {o.status === 'Proposed' && <Button size="small" color="error" onClick={() => setDeclining(o)}>Decline</Button>}
                {o.status === 'Accepted' && <Button size="small" variant="outlined" onClick={() => act(o, 'fulfil')}>Mark fulfilled</Button>}
              </Stack>
            ),
          },
        ]} />
      <ConfirmDialog open={Boolean(declining)} title="Decline offer?" consequence="Declined is final. The sponsor sees your reason."
        requireReason destructive confirmLabel="Decline" onClose={() => setDeclining(null)}
        onConfirm={async (reason) => { await offers.action(declining.id, 'decline', { reason }); list.reload() }} />
    </>
  )
}
