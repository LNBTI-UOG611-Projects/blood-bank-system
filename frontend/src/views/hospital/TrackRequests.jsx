import { Button } from '@mui/material'
import { useState } from 'react'
import { useLocation } from 'react-router-dom'
import ConfirmDialog from '../../components/ConfirmDialog.jsx'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import Notice from '../../components/Notice.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi } from '../../controllers/useApi.js'
import { requests } from '../../services/bbms.service.js'
import { COMPONENT_LABELS } from '../../utils/vocabulary.js'
import { formatDateTime } from '../../utils/time.js'

const CANCELLABLE = ['Submitted', 'UnderReview', 'WaitingForStock', 'PartiallyReserved', 'Reserved', 'PartiallyIssued']

export default function TrackRequests() {
  const list = useApi(() => requests.list())
  const location = useLocation()
  const [cancelling, setCancelling] = useState(null)
  const created = location.state?.created

  return (
    <>
      <PageHeader title="Track requests" updatedAt={list.loadedAt} actions={<Button onClick={list.reload}>Refresh</Button>} />
      <Notice message={created && `Request #${created} submitted.`} />
      <ErrorAlert error={list.error} />
      <DataTable rows={list.data}
        columns={[
          { key: 'id', label: 'Request', render: (r) => `#${r.id}` },
          { key: 'what', label: 'Group / component', render: (r) => `${r.blood_group} ${COMPONENT_LABELS[r.component]}` },
          { key: 'urgency', label: 'Urgency', render: (r) => <StatusBadge status={r.urgency} /> },
          { key: 'state', label: 'Status', render: (r) => <StatusBadge status={r.state} /> },
          { key: 'q', label: 'Requested / reserved / issued / remaining', render: (r) => `${r.quantity_requested} / ${r.active_reserved} / ${r.quantity_issued} / ${r.remaining}` },
          { key: 'submitted_at', label: 'Submitted', render: (r) => formatDateTime(r.submitted_at) },
          { key: 'bank', label: 'Blood bank', render: (r) => r.blood_bank.name },
          {
            key: 'a', label: '', render: (r) => CANCELLABLE.includes(r.state) &&
              <Button size="small" onClick={() => setCancelling(r)}>Cancel</Button>,
          },
        ]} />
      <ConfirmDialog
        open={Boolean(cancelling)}
        title={`Cancel request #${cancelling?.id}?`}
        consequence={['Submitted', 'UnderReview'].includes(cancelling?.state)
          ? 'The request will be Cancelled.'
          : 'Units are already allocated. This sends a cancellation request; issued units are never reversed.'}
        requireReason
        destructive
        confirmLabel="Request cancellation"
        onClose={() => setCancelling(null)}
        onConfirm={async (reason) => { await requests.action(cancelling.id, 'cancel', { reason }); list.reload() }}
      />
    </>
  )
}
