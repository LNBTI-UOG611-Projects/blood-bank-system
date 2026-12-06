import { Alert, Button, Checkbox, Paper, Stack, Typography } from '@mui/material'
import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { campaigns } from '../../services/bbms.service.js'
import { BLOOD_GROUPS } from '../../utils/vocabulary.js'
import { formatDate } from '../../utils/time.js'

/**
 * FR-36/FR-37: candidate list for human review — never "eligible donors"
 * (EXPERIENCE.md gap #3). Suppressed donors are shown but cannot be selected.
 */
export default function CandidateDonors() {
  const navigate = useNavigate()
  const [group, setGroup] = useState('')
  const result = useApi(() => campaigns.candidates({ blood_group: group }), [group])
  const [selected, setSelected] = useState([])
  const [form, setForm] = useState({ name: '', template: 'A synthetic donation camp needs donors this week. Reply if you can attend.' })
  const m = useMutation()

  const create = async () => {
    const c = await m.run(async () => {
      const created = await campaigns.create({ ...form, blood_group_filter: group || null })
      return campaigns.confirm(created.id, selected)
    })
    if (c) navigate(`/moic/campaigns?open=${c.id}`)
  }

  const rows = result.data?.rows || []
  return (
    <>
      <PageHeader title="Find candidate donors" subtitle="Candidate list — human review required. This is not an eligibility decision." />
      <Stack direction={{ xs: 'column', sm: 'row' }} spacing={2} sx={{ mb: 3, maxWidth: 520 }}>
        <FormField name="group" label="Blood group filter" value={group} onChange={(_, v) => setGroup(v)} options={['', ...BLOOD_GROUPS].map((g) => ({ value: g, label: g || 'Any' }))} />
      </Stack>
      <ErrorAlert error={result.error} />
      {result.data && (
        <Alert severity="info" sx={{ mb: 3 }}>
          Rule set {result.data.rule_set}: donors with no recorded donation in the last {result.data.interval_days} days (synthetic interval).
        </Alert>
      )}
      <DataTable rows={rows.map((r) => ({ ...r, id: r.donor.id }))} empty="No candidates match."
        columns={[
          {
            key: 'sel', label: 'Include', render: (r) => (
              <Checkbox disabled={r.suppressed} checked={selected.includes(r.id)} slotProps={{ input: { 'aria-label': `Include ${r.donor.display_name}` } }}
                onChange={(e) => setSelected((s) => (e.target.checked ? [...s, r.id] : s.filter((x) => x !== r.id)))} />
            ),
          },
          { key: 'name', label: 'Donor', render: (r) => r.donor.display_name },
          { key: 'g', label: 'Group', render: (r) => r.donor.blood_group || '—' },
          { key: 'last', label: 'Last donation', render: (r) => formatDate(r.last_donation_at) },
          { key: 'sup', label: 'Suppression', render: (r) => r.suppression_reason || '—' },
        ]} />
      <Paper sx={{ p: 5, mt: 5, maxWidth: 640 }}>
        <Typography variant="h2" sx={{ mb: 3 }}>Create call-up campaign</Typography>
        <Stack spacing={3}>
          <FormField name="name" label="Campaign name" value={form.name} onChange={(k, v) => setForm((f) => ({ ...f, [k]: v }))} errors={m.error?.fields} />
          <FormField name="template" label="Message (no screening, diagnosis or patient detail)" value={form.template}
            onChange={(k, v) => setForm((f) => ({ ...f, [k]: v }))} errors={m.error?.fields} multiline minRows={3} />
          <ErrorAlert error={m.error} />
          <Button variant="contained" disabled={!selected.length || !form.name || m.busy} onClick={create}>
            Confirm {selected.length} reviewed recipient(s)
          </Button>
        </Stack>
      </Paper>
    </>
  )
}
