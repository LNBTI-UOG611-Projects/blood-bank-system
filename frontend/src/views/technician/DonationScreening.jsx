import { Box, Button, Paper, Stack, Typography } from '@mui/material'
import { useState } from 'react'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import Notice from '../../components/Notice.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { donations, donors, units } from '../../services/bbms.service.js'
import { BLOOD_GROUPS, COMPONENT_LABELS, COMPONENTS } from '../../utils/vocabulary.js'
import { formatDateTime } from '../../utils/time.js'

/** FR-13–FR-15: record donation, supplied screening status, and linked units. */
export default function DonationScreening() {
  const list = useApi(() => donations.list())
  const [q, setQ] = useState('')
  const donorList = useApi(() => donors.list({ q }), [q])
  const m = useMutation()
  const [donation, setDonation] = useState({})
  const [unit, setUnit] = useState({ component: 'RedCells', volume_ml: 450, location: 'Fridge 1' })
  const [screen, setScreen] = useState({ status: 'Passed', scenario_reference: '' })
  const [target, setTarget] = useState(null)

  const record = async (e) => {
    e.preventDefault()
    if (await m.run(() => donations.create(donation), 'Donation recorded with screening Pending.')) list.reload()
  }
  const addUnit = async (d) => {
    const ok = await m.run(() => units.create({ ...unit, donation_id: d.id, blood_group: unit.blood_group || d.donor.blood_group }), 'Unit registered.')
    if (ok) list.reload()
  }
  const recordScreening = async (d) => {
    const ok = await m.run(() => donations.screening(d.id, screen), `Screening status ${screen.status} recorded (synthetic).`)
    if (ok) { list.reload(); setTarget(null) }
  }

  return (
    <>
      <PageHeader title="Donation & screening" subtitle="Screening status is supplied synthetic data. The system records it; it does not interpret results." />
      <Box sx={{ display: 'grid', gap: 5, gridTemplateColumns: { lg: '360px 1fr' } }}>
        <Paper sx={{ p: 5 }} component="form" onSubmit={record}>
          <Typography variant="h2" sx={{ mb: 3 }}>Record a donation</Typography>
          <Stack spacing={3}>
            <FormField name="q" label="Find donor" value={q} onChange={(_, v) => setQ(v)} />
            <FormField name="donor_id" label="Donor" value={donation.donor_id} onChange={(k, v) => setDonation((d) => ({ ...d, [k]: v }))}
              options={(donorList.data || []).map((d) => ({ value: d.id, label: `${d.display_name} (${d.blood_group || '?'})` }))} errors={m.error?.fields} />
            <FormField name="collected_at" label="Collected at" type="datetime-local" value={donation.collected_at}
              onChange={(k, v) => setDonation((d) => ({ ...d, [k]: v }))} slotProps={{ inputLabel: { shrink: true } }} errors={m.error?.fields} />
            <Button type="submit" variant="contained" disabled={!donation.donor_id || m.busy}>Record donation</Button>
          </Stack>
          <Typography variant="h3" sx={{ mt: 6, mb: 2 }}>Unit details for “Add unit”</Typography>
          <Stack spacing={3}>
            <FormField name="unit_code" label="Unit ID" value={unit.unit_code} onChange={(k, v) => setUnit((u) => ({ ...u, [k]: v }))} errors={m.error?.fields} />
            <FormField name="component" label="Component" value={unit.component} onChange={(k, v) => setUnit((u) => ({ ...u, [k]: v }))}
              options={COMPONENTS.map((c) => ({ value: c, label: COMPONENT_LABELS[c] }))} />
            <FormField name="blood_group" label="Blood group (defaults to donor's)" value={unit.blood_group} onChange={(k, v) => setUnit((u) => ({ ...u, [k]: v }))} options={BLOOD_GROUPS} />
            <FormField name="volume_ml" label="Volume (ml)" type="number" value={unit.volume_ml} onChange={(k, v) => setUnit((u) => ({ ...u, [k]: v }))} errors={m.error?.fields} />
            <FormField name="location" label="Storage location" value={unit.location} onChange={(k, v) => setUnit((u) => ({ ...u, [k]: v }))} />
          </Stack>
        </Paper>
        <Box>
          <ErrorAlert error={m.error || list.error} />
          <Notice message={m.notice} />
          {target && (
            <Paper sx={{ p: 4, my: 3 }}>
              <Typography variant="h3" sx={{ mb: 2 }}>Screening status for donation #{target.id}</Typography>
              <Stack direction={{ xs: 'column', sm: 'row' }} spacing={2}>
                <FormField name="status" label="Supplied status" value={screen.status} onChange={(k, v) => setScreen((s) => ({ ...s, [k]: v }))} options={['Pending', 'Passed', 'Failed']} />
                <FormField name="scenario_reference" label="Scenario / source reference" value={screen.scenario_reference} onChange={(k, v) => setScreen((s) => ({ ...s, [k]: v }))} />
                {target.screening_status !== 'Pending' && (
                  <FormField name="correction_reason" label="Correction reason" value={screen.correction_reason} onChange={(k, v) => setScreen((s) => ({ ...s, [k]: v }))} />
                )}
                <Button variant="contained" onClick={() => recordScreening(target)} disabled={!screen.scenario_reference}>Record</Button>
                <Button onClick={() => setTarget(null)}>Close</Button>
              </Stack>
            </Paper>
          )}
          <DataTable rows={list.data} caption="Recent donations"
            columns={[
              { key: 'id', label: '#', render: (d) => d.id },
              { key: 'donor', label: 'Donor', render: (d) => `${d.donor.display_name} (${d.donor.blood_group || '?'})` },
              { key: 'collected_at', label: 'Collected', render: (d) => formatDateTime(d.collected_at) },
              { key: 'screening_status', label: 'Screening', render: (d) => <StatusBadge status={d.screening_status} /> },
              { key: 'units', label: 'Units', render: (d) => d.units.map((u) => `${u.unit_code} (${u.state})`).join(', ') || '—' },
              {
                key: 'a', label: '', render: (d) => (
                  <Stack direction="row" spacing={1}>
                    <Button size="small" onClick={() => setTarget(d)}>Screening</Button>
                    <Button size="small" variant="outlined" disabled={!unit.unit_code} onClick={() => addUnit(d)}>Add unit</Button>
                  </Stack>
                ),
              },
            ]} />
        </Box>
      </Box>
    </>
  )
}
