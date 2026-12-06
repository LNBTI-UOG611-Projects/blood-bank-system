import { Button, Stack } from '@mui/material'
import { useState } from 'react'
import { useNavigate } from 'react-router-dom'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import { useAuth } from '../../controllers/useAuth.js'
import { registerSponsor } from '../../services/auth.service.js'
import AuthCard from './AuthCard.jsx'

export default function RegisterSponsorPage() {
  const { adopt } = useAuth()
  const navigate = useNavigate()
  const [form, setForm] = useState({ kind: 'organisation' })
  const [error, setError] = useState(null)
  const set = (k, v) => setForm((f) => ({ ...f, [k]: v }))

  const submit = async (e) => {
    e.preventDefault()
    try {
      adopt(await registerSponsor(form))
      navigate('/sponsor')
    } catch (err) {
      setError(err)
    }
  }

  return (
    <AuthCard title="Register as a sponsor">
      <form onSubmit={submit}>
        <Stack spacing={3}>
          <FormField name="kind" label="Sponsor type" value={form.kind} onChange={set}
            options={[{ value: 'organisation', label: 'Organisation' }, { value: 'person', label: 'Individual' }]} />
          {form.kind === 'organisation' && (
            <FormField name="organisation_name" label="Organisation name" value={form.organisation_name} onChange={set} />
          )}
          <FormField name="full_name" label="Contact name" value={form.full_name} onChange={set} errors={error?.fields} required />
          <FormField name="email" label="Email" type="email" value={form.email} onChange={set} errors={error?.fields} required />
          <FormField name="password" label="Password (min 8 characters)" type="password" value={form.password} onChange={set} errors={error?.fields} required />
          <FormField name="contact_phone" label="Contact phone" value={form.contact_phone} onChange={set} />
          <ErrorAlert error={error} />
          <Button type="submit" variant="contained" size="large">Create account</Button>
        </Stack>
      </form>
    </AuthCard>
  )
}
