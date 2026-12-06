import { Button, Checkbox, FormControlLabel, Stack } from '@mui/material'
import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import { useApi } from '../../controllers/useApi.js'
import { useAuth } from '../../controllers/useAuth.js'
import { registerDonor } from '../../services/auth.service.js'
import { publicBloodBanks } from '../../services/bbms.service.js'
import { BLOOD_GROUPS } from '../../utils/vocabulary.js'
import AuthCard from './AuthCard.jsx'

export default function RegisterDonorPage() {
  const { adopt } = useAuth()
  const navigate = useNavigate()
  const banks = useApi(publicBloodBanks)
  const [form, setForm] = useState({ sms_consent: false })
  const [error, setError] = useState(null)
  const set = (k, v) => setForm((f) => ({ ...f, [k]: v }))

  const submit = async (e) => {
    e.preventDefault()
    try {
      adopt(await registerDonor(form))
      navigate('/donor')
    } catch (err) {
      setError(err)
    }
  }

  return (
    <AuthCard title="Register as a donor">
      <form onSubmit={submit}>
        <Stack spacing={3}>
          <FormField name="full_name" label="Full name (synthetic)" value={form.full_name} onChange={set} errors={error?.fields} required />
          <FormField name="email" label="Email" type="email" value={form.email} onChange={set} errors={error?.fields} required />
          <FormField name="password" label="Password (min 8 characters)" type="password" value={form.password} onChange={set} errors={error?.fields} required />
          <FormField name="phone" label="Mobile number (synthetic)" value={form.phone} onChange={set} />
          <FormField name="blood_group" label="Blood group (if known)" value={form.blood_group} onChange={set} options={BLOOD_GROUPS} />
          <FormField name="home_bank_id" label="Nearest blood bank" value={form.home_bank_id} onChange={set}
            options={(banks.data || []).map((b) => ({ value: b.id, label: b.name }))} />
          <FormControlLabel
            control={<Checkbox checked={form.sms_consent} onChange={(e) => set('sms_consent', e.target.checked)} />}
            label="I agree to receive simulated SMS call-ups. I can opt out at any time."
          />
          <ErrorAlert error={error} />
          <Button type="submit" variant="contained" size="large">Create account</Button>
        </Stack>
      </form>
    </AuthCard>
  )
}
