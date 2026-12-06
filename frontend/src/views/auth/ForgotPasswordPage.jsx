import { Alert, Button, Link, Stack, TextField } from '@mui/material'
import { useState } from 'react'
import { Link as RouterLink } from 'react-router-dom'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import { forgotPassword, resetPassword } from '../../services/auth.service.js'
import AuthCard from './AuthCard.jsx'

/** Account recovery uses a reset; an existing credential is never disclosed (FR-02). */
export default function ForgotPasswordPage() {
  const [email, setEmail] = useState('')
  const [token, setToken] = useState('')
  const [password, setPassword] = useState('')
  const [message, setMessage] = useState(null)
  const [error, setError] = useState(null)

  const request = async (e) => {
    e.preventDefault()
    setError(null)
    try {
      setMessage((await forgotPassword(email)).message)
    } catch (err) {
      setError(err)
    }
  }

  const reset = async (e) => {
    e.preventDefault()
    setError(null)
    try {
      setMessage((await resetPassword(token, password)).message)
    } catch (err) {
      setError(err)
    }
  }

  return (
    <AuthCard title="Reset password">
      <Stack spacing={4}>
        <form onSubmit={request}>
          <Stack spacing={2}>
            <TextField label="Account email" type="email" value={email} onChange={(e) => setEmail(e.target.value)} required />
            <Button type="submit" variant="outlined">Request reset</Button>
          </Stack>
        </form>
        <form onSubmit={reset}>
          <Stack spacing={2}>
            <TextField label="Reset token (simulated delivery)" value={token} onChange={(e) => setToken(e.target.value)} required />
            <TextField label="New password" type="password" value={password} onChange={(e) => setPassword(e.target.value)} required />
            <Button type="submit" variant="contained">Set new password</Button>
          </Stack>
        </form>
        {message && <Alert severity="info">{message}</Alert>}
        <ErrorAlert error={error} />
        <Link component={RouterLink} to="/login">Back to sign in</Link>
      </Stack>
    </AuthCard>
  )
}
