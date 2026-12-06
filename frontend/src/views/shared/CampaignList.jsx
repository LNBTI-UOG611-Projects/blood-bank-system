import { Alert, Box, Button, Paper, Stack, Typography } from '@mui/material'
import { useState } from 'react'
import { useSearchParams } from 'react-router-dom'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import Notice from '../../components/Notice.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { campaigns } from '../../services/bbms.service.js'
import { formatDateTime } from '../../utils/time.js'

/** FR-38/FR-39: campaign detail with truthful simulated message states. */
export default function CampaignList({ title, children }) {
  const [params] = useSearchParams()
  const list = useApi(() => campaigns.list())
  const [openId, setOpenId] = useState(params.get('open'))
  const detail = useApi(() => (openId ? campaigns.show(openId) : Promise.resolve(null)), [openId])
  const m = useMutation()

  const dispatch = async () => {
    if (await m.run(() => campaigns.dispatch(openId), 'Simulated send attempted. Consent was rechecked for every recipient.')) {
      detail.reload()
      list.reload()
    }
  }
  const confirmRegistrants = async () => {
    if (await m.run(() => campaigns.confirm(openId, []), 'Recipients confirmed from current camp registrations.')) detail.reload()
  }

  const c = detail.data
  return (
    <>
      <PageHeader title={title} subtitle="Simulated SMS — nothing is delivered to a real phone." />
      {children?.({ reload: list.reload, open: setOpenId })}
      <ErrorAlert error={list.error} />
      <Box sx={{ display: 'grid', gap: 5, gridTemplateColumns: { lg: c ? '1fr 1fr' : '1fr' } }}>
        <DataTable rows={list.data} empty="No campaigns yet."
          columns={[
            { key: 'name', label: 'Campaign' },
            { key: 'status', label: 'Status', render: (x) => <StatusBadge status={x.status === 'Sent' ? 'Completed' : x.status} label={x.status} /> },
            { key: 'counts', label: 'Messages', render: (x) => Object.entries(x.counts).map(([k, v]) => `${k}: ${v}`).join(', ') || '—' },
            { key: 'created_at', label: 'Created', render: (x) => formatDateTime(x.created_at) },
            { key: 'o', label: '', render: (x) => <Button size="small" onClick={() => setOpenId(String(x.id))}>Open</Button> },
          ]} />
        {c && (
          <Paper sx={{ p: 5 }}>
            <Typography variant="h2">{c.name}</Typography>
            <Typography variant="body2" sx={{ my: 2 }}>“{c.template}”</Typography>
            {c.rule_set && <Typography variant="caption" color="text.secondary">Rule set {c.rule_set}</Typography>}
            <Alert severity="info" sx={{ my: 3 }}>Retries reuse the same logical message per donor. Opt-outs are honoured at every attempt.</Alert>
            <Stack direction="row" spacing={2} sx={{ mb: 3 }}>
              {c.status === 'Draft' && c.kind === 'camp_notice' && <Button variant="outlined" onClick={confirmRegistrants}>Confirm camp registrants</Button>}
              {c.status !== 'Draft' && <Button variant="contained" onClick={dispatch} disabled={m.busy}>Send / retry (simulated)</Button>}
            </Stack>
            <ErrorAlert error={m.error} />
            <Notice message={m.notice} />
            <DataTable rows={c.messages} empty="No recipients confirmed."
              columns={[
                { key: 'donor', label: 'Donor', render: (x) => x.donor.display_name },
                { key: 'state', label: 'State', render: (x) => <StatusBadge status={x.state} label={x.state === 'SimulatedDelivered' ? 'Simulated — not delivered' : undefined} /> },
                { key: 'attempts', label: 'Attempts' },
                { key: 'why', label: 'Detail', render: (x) => x.suppression_reason || (x.response ? `Replied: ${x.response}` : '—') },
              ]} />
          </Paper>
        )}
      </Box>
    </>
  )
}
