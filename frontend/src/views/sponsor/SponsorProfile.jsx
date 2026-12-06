import { Button, Paper, Stack } from '@mui/material'
import { useState } from 'react'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import Loading from '../../components/Loading.jsx'
import Notice from '../../components/Notice.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { me } from '../../services/bbms.service.js'

export default function SponsorProfile() {
  const profile = useApi(() => me.sponsor())
  if (!profile.data) return profile.error ? <ErrorAlert error={profile.error} /> : <Loading />
  return <SponsorProfileForm initial={profile.data} />
}

function SponsorProfileForm({ initial }) {
  const m = useMutation()
  const [form, setForm] = useState(initial)
  const set = (k, v) => setForm((f) => ({ ...f, [k]: v }))

  const save = (e) => {
    e.preventDefault()
    const { display_name, contact_phone, contact_email, kind } = form
    m.run(() => me.updateSponsor({ display_name, contact_phone, contact_email, kind }), 'Profile saved.')
  }

  return (
    <>
      <PageHeader title="Organisation profile" />
      <Paper sx={{ p: 5, maxWidth: 560 }} component="form" onSubmit={save}>
        <Stack spacing={3}>
          <FormField name="display_name" label="Name" value={form.display_name} onChange={set} errors={m.error?.fields} />
          <FormField name="kind" label="Type" value={form.kind} onChange={set} options={[{ value: 'organisation', label: 'Organisation' }, { value: 'person', label: 'Individual' }]} />
          <FormField name="contact_phone" label="Contact phone" value={form.contact_phone} onChange={set} />
          <FormField name="contact_email" label="Contact email" value={form.contact_email} onChange={set} />
          <ErrorAlert error={m.error} />
          <Notice message={m.notice} />
          <Button type="submit" variant="contained" disabled={m.busy}>Save</Button>
        </Stack>
      </Paper>
    </>
  )
}
