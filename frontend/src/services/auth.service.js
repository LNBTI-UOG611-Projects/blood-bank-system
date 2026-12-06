import api, { tokenStore } from './api.js'

export async function login(email, password) {
  const { data } = await api.post('/auth/login', { email, password })
  tokenStore.set(data.token)
  return data.user
}

export async function logout() {
  try {
    await api.delete('/auth/logout')
  } finally {
    tokenStore.clear()
  }
}

export async function currentUser() {
  if (!tokenStore.get()) return null
  const { data } = await api.get('/auth/me')
  return data.user
}

export async function registerDonor(donor) {
  const { data } = await api.post('/register/donor', { donor })
  tokenStore.set(data.token)
  return data.user
}

export async function registerSponsor(sponsor) {
  const { data } = await api.post('/register/sponsor', { sponsor })
  tokenStore.set(data.token)
  return data.user
}

export const forgotPassword = (email) => api.post('/auth/password/forgot', { email }).then((r) => r.data)
export const resetPassword = (token, password) => api.post('/auth/password/reset', { token, password }).then((r) => r.data)
