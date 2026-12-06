import { Button, Link, Stack, TextField, Typography } from '@mui/material'
import { useState } from 'react'
import { Link as RouterLink, Navigate, useNavigate } from 'react-router-dom'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import { useAuth } from '../../controllers/useAuth.js'
import { ROLE_HOME } from '../../utils/roles.js'
import AuthCard from './AuthCard.jsx'

export default function LoginPage() {
  const { user, login } = useAuth()
  const navigate = useNavigate()
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState(null)
  const [busy, setBusy] = useState(false)

  if (user) return <Navigate to={ROLE_HOME[user.role]} replace />

  const submit = async (e) => {
    e.preventDefault()
    setBusy(true)
    setError(null)
    try {
      const u = await login(email, password)
      navigate(ROLE_HOME[u.role], { replace: true })
    } catch (err) {
      setError(err)
    } finally {
      setBusy(false)
    }
  }

  return (
    <AuthCard title="Sign in">
      <form onSubmit={submit} noValidate>
        <Stack spacing={4}>
          <TextField label="Email" type="email" autoComplete="username" value={email} onChange={(e) => setEmail(e.target.value)} required />
          <TextField label="Password" type="password" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} required />
          <ErrorAlert error={error} />
          <Button type="submit" variant="contained" size="large" disabled={busy}>Sign in</Button>
          <Link component={RouterLink} to="/forgot-password">Forgot password?</Link>
          <Typography variant="body2" color="text.secondary">
            New donor? <Link component={RouterLink} to="/register/donor">Register</Link> · Sponsor?{' '}
            <Link component={RouterLink} to="/register/sponsor">Register an organisation</Link>
          </Typography>
          <Typography variant="caption" color="text.secondary">
            Staff accounts are created by an Admin. Demo accounts: see backend/db/seeds.rb.
          </Typography>
        </Stack>
      </form>
    </AuthCard>
  )
}
