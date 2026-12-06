import { Button } from '@mui/material'
import { useState } from 'react'
import ConfirmDialog from '../../components/ConfirmDialog.jsx'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi } from '../../controllers/useApi.js'
import { offers } from '../../services/bbms.service.js'
import { formatDateTime } from '../../utils/time.js'

export default function SponsorOffers() {
  const list = useApi(() => offers.list())
  const [withdrawing, setWithdrawing] = useState(null)
  return (
    <>
      <PageHeader title="My sponsorships" />
      <ErrorAlert error={list.error} />
      <DataTable rows={list.data} empty="You have not offered support yet."
        columns={[
          { key: 'camp', label: 'Camp', render: (o) => o.camp.name },
          { key: 'description', label: 'Support' },
          { key: 'quantity_detail', label: 'Quantity' },
          { key: 'status', label: 'Status', render: (o) => <StatusBadge status={o.status} /> },
          { key: 'decision_reason', label: 'Note', render: (o) => o.decision_reason || '—' },
          { key: 'created_at', label: 'Offered', render: (o) => formatDateTime(o.created_at) },
          {
            key: 'a', label: '', render: (o) => ['Proposed', 'Accepted'].includes(o.status) &&
              <Button size="small" onClick={() => setWithdrawing(o)}>Withdraw</Button>,
          },
        ]} />
      <ConfirmDialog
        open={Boolean(withdrawing)}
        title="Withdraw offer?"
        consequence="Withdrawn is final. The camp manager will see the offer as Withdrawn."
        confirmLabel="Withdraw"
        destructive
        onClose={() => setWithdrawing(null)}
        onConfirm={async (reason) => { await offers.action(withdrawing.id, 'withdraw', { reason }); list.reload() }}
      />
    </>
  )
}
