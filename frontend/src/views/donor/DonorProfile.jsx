import { Button, FormControlLabel, Paper, Stack, Switch, Typography } from '@mui/material'
import { useState } from 'react'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import Loading from '../../components/Loading.jsx'
import Notice from '../../components/Notice.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { me } from '../../services/bbms.service.js'
import { formatDateTime } from '../../utils/time.js'

/** FR-05: own profile and consent controls, with consent source/time shown. */
export default function DonorProfile() {
  const profile = useApi(() => me.donor())
  if (!profile.data) return profile.error ? <ErrorAlert error={profile.error} /> : <Loading />
  return <DonorProfileForm initial={profile.data} />
}

function DonorProfileForm({ initial }) {
  const m = useMutation()
  const [form, setForm] = useState(initial)
  const set = (k, v) => setForm((f) => ({ ...f, [k]: v }))


  const save = async (e) => {
    e.preventDefault()
    const { display_name, phone, district, communication_preference, do_not_contact } = form
    const saved = await m.run(() => me.updateDonor({ display_name, phone, district, communication_preference, do_not_contact }), 'Profile saved.')
    if (saved) setForm(saved)
  }

  return (
    <>
      <PageHeader title="Profile & consent" />
      <Paper sx={{ p: 5, maxWidth: 560 }} component="form" onSubmit={save}>
        <Stack spacing={3}>
          <FormField name="display_name" label="Name" value={form.display_name} onChange={set} errors={m.error?.fields} />
          <FormField name="phone" label="Mobile number" value={form.phone} onChange={set} errors={m.error?.fields} />
          <FormField name="district" label="District" value={form.district} onChange={set} />
          <Typography variant="body2">Blood group on record: <strong>{form.blood_group || 'Not recorded'}</strong></Typography>
          <Typography variant="h3" sx={{ pt: 2 }}>Communication preferences</Typography>
          <FormControlLabel
            control={<Switch checked={form.communication_preference === 'sms'} onChange={(e) => set('communication_preference', e.target.checked ? 'sms' : 'none')} />}
            label="Receive simulated SMS call-ups"
          />
          <FormControlLabel
            control={<Switch checked={form.do_not_contact} onChange={(e) => set('do_not_contact', e.target.checked)} />}
            label="Do not contact me"
          />
          <Typography variant="caption" color="text.secondary">
            Consent recorded via {form.consent_source || '—'} on {formatDateTime(form.consent_recorded_at)}.
            Your current choice is checked again before every simulated message.
            {form.suppression_reason && ` Call-ups are currently suppressed: ${form.suppression_reason}.`}
          </Typography>
          <ErrorAlert error={m.error} />
          <Notice message={m.notice} />
          <Button type="submit" variant="contained" disabled={m.busy}>Save</Button>
        </Stack>
      </Paper>
    </>
  )
}
