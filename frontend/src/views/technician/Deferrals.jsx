import { Button, Paper, Stack } from '@mui/material'
import { useState } from 'react'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import Notice from '../../components/Notice.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { donors } from '../../services/bbms.service.js'

/** FR-23 (Should): coded deferral only; no clinical reason or policy is inferred. */
export default function Deferrals() {
  const [q, setQ] = useState('')
  const list = useApi(() => donors.list({ q }), [q])
  const m = useMutation()
  const [form, setForm] = useState({ code: 'SYN-TEMP', starts_on: new Date().toISOString().slice(0, 10) })
  const set = (k, v) => setForm((f) => ({ ...f, [k]: v }))

  const submit = async (e) => {
    e.preventDefault()
    const { donor_id, ...deferral } = form
    await m.run(() => donors.defer(donor_id, deferral), 'Deferral recorded. The donor is suppressed from call-ups while it is active.')
  }

  return (
    <>
      <PageHeader title="Deferrals" subtitle="Record a coded deferral period. Do not enter clinical detail." />
      <Paper sx={{ p: 5, maxWidth: 560 }} component="form" onSubmit={submit}>
        <Stack spacing={3}>
          <FormField name="q" label="Find donor" value={q} onChange={(_, v) => setQ(v)} />
          <FormField name="donor_id" label="Donor" value={form.donor_id} onChange={set}
            options={(list.data || []).map((d) => ({ value: d.id, label: `${d.display_name} (${d.blood_group || '?'})` }))} />
          <FormField name="code" label="Deferral code" value={form.code} onChange={set} errors={m.error?.fields} />
          <FormField name="starts_on" label="Starts" type="date" value={form.starts_on} onChange={set} slotProps={{ inputLabel: { shrink: true } }} />
          <FormField name="ends_on" label="Ends (optional)" type="date" value={form.ends_on} onChange={set} slotProps={{ inputLabel: { shrink: true } }} />
          <ErrorAlert error={m.error} />
          <Notice message={m.notice} />
          <Button type="submit" variant="contained" disabled={!form.donor_id || m.busy}>Record deferral</Button>
        </Stack>
      </Paper>
    </>
  )
}
