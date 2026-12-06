import { useCallback, useEffect, useMemo, useState } from 'react'
import { setUnauthenticatedHandler } from '../services/api.js'
import * as authService from '../services/auth.service.js'
import { AuthContext } from './auth-context.js'

export function AuthProvider({ children }) {
  const [user, setUser] = useState(null)
  const [loading, setLoading] = useState(true)

  useEffect(() => {
    setUnauthenticatedHandler(() => setUser(null))
    authService
      .currentUser()
      .then(setUser)
      .catch(() => setUser(null))
      .finally(() => setLoading(false))
  }, [])

  const login = useCallback(async (email, password) => {
    const u = await authService.login(email, password)
    setUser(u)
    return u
  }, [])

  const logout = useCallback(async () => {
    await authService.logout()
    setUser(null)
  }, [])

  const adopt = useCallback((u) => setUser(u), [])

  const value = useMemo(() => ({ user, loading, login, logout, adopt }), [user, loading, login, logout, adopt])
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>
}
