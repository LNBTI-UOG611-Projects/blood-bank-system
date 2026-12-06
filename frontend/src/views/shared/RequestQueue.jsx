import { Box, Button, ToggleButton, ToggleButtonGroup } from '@mui/material'
import { useState } from 'react'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi } from '../../controllers/useApi.js'
import { requests } from '../../services/bbms.service.js'
import { COMPONENT_LABELS } from '../../utils/vocabulary.js'
import { formatDateTime, minutesUntil } from '../../utils/time.js'
import RequestDetailPanel from './RequestDetailPanel.jsx'

/** Server-ordered queue: High before Standard, FIFO within tier (FR-28). */
export default function RequestQueue({ title = 'Request queue' }) {
  const [scope, setScope] = useState('open')
  const list = useApi(() => requests.list({ scope }), [scope])
  const [selected, setSelected] = useState(null)
  return (
    <>
      <PageHeader title={title} subtitle="High before Standard; first-in, first-out within each tier." updatedAt={list.loadedAt}
        actions={<Button onClick={list.reload}>Refresh</Button>} />
      <ToggleButtonGroup size="small" exclusive value={scope} onChange={(_, v) => v && setScope(v)} sx={{ mb: 3 }} aria-label="Request scope">
        <ToggleButton value="open">Open queue</ToggleButton>
        <ToggleButton value="all">All requests</ToggleButton>
      </ToggleButtonGroup>
      <ErrorAlert error={list.error} onRetry={list.reload} />
      <Box sx={{ display: 'grid', gap: 5, gridTemplateColumns: { xl: selected ? '1fr 1fr' : '1fr' } }}>
        <DataTable rows={list.data} empty="No requests in this queue."
          columns={[
            { key: 'pos', label: '#', render: (r) => `#${r.id}` },
            { key: 'urgency', label: 'Urgency', render: (r) => <StatusBadge status={r.urgency} /> },
            { key: 'what', label: 'Need', render: (r) => `${r.blood_group} ${COMPONENT_LABELS[r.component]} × ${r.remaining}` },
            { key: 'hospital', label: 'Hospital', render: (r) => r.hospital.name },
            { key: 'state', label: 'Status', render: (r) => <StatusBadge status={r.state} /> },
            { key: 'wait', label: 'Waiting', render: (r) => `${-minutesUntil(r.tier_entered_at)} min` },
            { key: 'submitted', label: 'Submitted', render: (r) => formatDateTime(r.submitted_at) },
            { key: 'open', label: '', render: (r) => <Button size="small" onClick={() => setSelected(r.id)}>Open</Button> },
          ]} />
        {selected && <RequestDetailPanel key={selected} requestId={selected} onChanged={list.reload} />}
      </Box>
    </>
  )
}
