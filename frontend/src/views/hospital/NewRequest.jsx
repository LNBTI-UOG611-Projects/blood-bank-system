import { Alert, Box, Button, Paper, Stack, Typography } from '@mui/material'
import { useMemo, useState } from 'react'
import { useNavigate } from 'react-router-dom'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import StockTable from '../../components/StockTable.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { requests, stock } from '../../services/bbms.service.js'
import { BLOOD_GROUPS, COMPONENT_LABELS, COMPONENTS, URGENCIES } from '../../utils/vocabulary.js'

/** FR-25: no patient name or identifier field exists (EXPERIENCE.md gap #1). */
export default function NewRequest() {
  const navigate = useNavigate()
  const banks = useApi(() => stock.banks())
  const [form, setForm] = useState({ urgency: 'Standard', component: 'RedCells', quantity_requested: 1 })
  const bankId = form.blood_bank_id || banks.data?.[0]?.id
  const agg = useApi(() => (bankId ? stock.show({ blood_bank_id: bankId }) : Promise.resolve(null)), [bankId])
  const m = useMutation()
  // One key per form instance: a retried submit is the same logical request.
  const idempotencyKey = useMemo(() => crypto.randomUUID(), [])
  const set = (k, v) => setForm((f) => ({ ...f, [k]: v }))

  const submit = async (e) => {
    e.preventDefault()
    const created = await m.run(() => requests.create({ ...form, blood_bank_id: bankId }, idempotencyKey))
    if (created) navigate('/hospital/requests', { state: { created: created.id } })
  }

  return (
    <Box sx={{ display: 'grid', gap: 6, gridTemplateColumns: { lg: '1fr 1fr' } }}>
      <Paper sx={{ p: 5 }} component="form" onSubmit={submit}>
        <Typography variant="h1" sx={{ mb: 4 }}>New blood request</Typography>
        <Stack spacing={3}>
          <FormField name="blood_bank_id" label="Assigned blood bank" value={bankId} onChange={set}
            options={(banks.data || []).map((b) => ({ value: b.id, label: b.name }))} errors={m.error?.fields} />
          <FormField name="blood_group" label="Blood group" value={form.blood_group} onChange={set} options={BLOOD_GROUPS} errors={m.error?.fields} required />
          <FormField name="component" label="Component" value={form.component} onChange={set}
            options={COMPONENTS.map((c) => ({ value: c, label: COMPONENT_LABELS[c] }))} errors={m.error?.fields} />
          <FormField name="quantity_requested" label="Units (whole number)" type="number" value={form.quantity_requested} onChange={set}
            errors={m.error?.fields} slotProps={{ htmlInput: { min: 1, step: 1 } }} />
          <FormField name="urgency" label="Initial urgency" value={form.urgency} onChange={set} options={URGENCIES}
            helperText="High is processed before Standard. Only a blood bank manager can change it later." />
          <FormField name="reference_code" label="Ward / request reference (non-identifying)" value={form.reference_code} onChange={set}
            errors={m.error?.fields} helperText="Do not enter patient names, NIC or record numbers." />
          <FormField name="note" label="Note (optional, non-identifying)" value={form.note} onChange={set} errors={m.error?.fields} multiline minRows={2} />
          <ErrorAlert error={m.error} />
          <Button type="submit" variant="contained" size="large" disabled={m.busy || !bankId}>Submit request</Button>
        </Stack>
      </Paper>
      <Box>
        <Typography variant="h2" sx={{ mb: 2 }}>Assigned bank stock</Typography>
        <Alert severity="info" sx={{ mb: 3 }}>Aggregate counts only. Synthetic stock — availability is not a reservation.</Alert>
        {agg.data && <StockTable rows={agg.data.rows} showWarnings={false} />}
      </Box>
    </Box>
  )
}
