import { Button, Paper, Stack, Typography } from '@mui/material'
import { useState } from 'react'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { campaigns, camps } from '../../services/bbms.service.js'
import CampaignList from '../shared/CampaignList.jsx'

function NewNotice({ reload, open }) {
  const list = useApi(() => camps.list())
  const [form, setForm] = useState({ name: '', template: '' })
  const m = useMutation()
  const set = (k, v) => setForm((f) => ({ ...f, [k]: v }))
  const create = async () => {
    const c = await m.run(() => campaigns.create(form))
    if (c) { reload(); open(String(c.id)); setForm({ name: '', template: '' }) }
  }
  return (
    <Paper sx={{ p: 5, mb: 5, maxWidth: 640 }}>
      <Typography variant="h2" sx={{ mb: 3 }}>New camp notice</Typography>
      <Stack spacing={3}>
        <FormField name="camp_id" label="Camp" value={form.camp_id} onChange={set}
          options={(list.data || []).filter((c) => ['Published', 'Cancelled'].includes(c.status)).map((c) => ({ value: c.id, label: `${c.name} (${c.status})` }))} />
        <FormField name="name" label="Notice name" value={form.name} onChange={set} errors={m.error?.fields} />
        <FormField name="template" label="Message" value={form.template} onChange={set} errors={m.error?.fields} multiline minRows={2} />
        <ErrorAlert error={m.error} />
        <Button variant="contained" onClick={create} disabled={!form.camp_id || m.busy}>Create notice</Button>
      </Stack>
    </Paper>
  )
}

export default function CampNotices() {
  return <CampaignList title="Camp SMS (simulated)">{(p) => <NewNotice {...p} />}</CampaignList>
}
