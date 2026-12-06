import { Button, Stack, Typography } from '@mui/material'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import Notice from '../../components/Notice.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { me } from '../../services/bbms.service.js'
import { formatDateTime } from '../../utils/time.js'

export default function DonorHistory() {
  const donations = useApi(() => me.donations())
  const messages = useApi(() => me.messages())
  const m = useMutation()

  const respond = async (id, response) => {
    if (await m.run(() => me.respond(id, response), 'Your response was recorded.')) messages.reload()
  }

  return (
    <>
      <PageHeader title="Donation history & SMS" />
      <ErrorAlert error={donations.error || messages.error || m.error} />
      <Notice message={m.notice} />
      <Typography variant="h2" sx={{ mb: 3 }}>My donations</Typography>
      <DataTable rows={donations.data} empty="No donations recorded yet."
        columns={[
          { key: 'collected_at', label: 'Date', render: (d) => formatDateTime(d.collected_at) },
          { key: 'blood_bank', label: 'Blood bank' },
          { key: 'camp', label: 'Camp', render: (d) => d.camp || '—' },
        ]} />
      <Typography variant="h2" sx={{ mt: 8, mb: 1 }}>Call-up messages</Typography>
      <Typography variant="caption" color="text.secondary" component="p" sx={{ mb: 3 }}>
        Simulated SMS — not delivered. A call-up is an invitation, not a decision that you are eligible to donate.
      </Typography>
      <DataTable rows={messages.data} empty="No call-ups."
        columns={[
          { key: 'campaign', label: 'Campaign' },
          { key: 'body', label: 'Message' },
          { key: 'state', label: 'Status', render: (x) => <StatusBadge status={x.state} label={x.response ? `Replied: ${x.response}` : undefined} /> },
          {
            key: 'reply', label: 'Reply', render: (x) => (
              <Stack direction="row" spacing={1}>
                <Button size="small" variant="outlined" onClick={() => respond(x.id, 'Accepted')}>I can come</Button>
                <Button size="small" onClick={() => respond(x.id, 'Declined')}>Not now</Button>
              </Stack>
            ),
          },
        ]} />
    </>
  )
}
