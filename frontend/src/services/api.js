import axios from 'axios'

const TOKEN_KEY = 'bbms.token'

export const tokenStore = {
  get: () => sessionStorage.getItem(TOKEN_KEY),
  set: (t) => sessionStorage.setItem(TOKEN_KEY, t),
  clear: () => sessionStorage.removeItem(TOKEN_KEY),
}

const api = axios.create({
  baseURL: import.meta.env.VITE_API_BASE_URL || '/api/v1',
  headers: { 'Content-Type': 'application/json' },
})

api.interceptors.request.use((config) => {
  const token = tokenStore.get()
  if (token) config.headers.Authorization = `Bearer ${token}`
  return config
})

let onUnauthenticated = () => {}
export function setUnauthenticatedHandler(fn) {
  onUnauthenticated = fn
}

/**
 * Normalises Rails error bodies: { error: { code, message, details, fields } }.
 * Errors are never success-shaped (PRD §7.3).
 */
export class ApiError extends Error {
  constructor(status, body) {
    const err = body?.error ?? {}
    super(err.message || (status ? `Request failed (${status})` : 'Network error. Check your connection and retry.'))
    this.status = status
    this.code = err.code || (status ? 'HTTP_ERROR' : 'NETWORK')
    this.details = err.details
    this.fields = err.fields || {}
  }
}

api.interceptors.response.use(
  (res) => res,
  (error) => {
    const status = error.response?.status
    if (status === 401 && tokenStore.get()) {
      tokenStore.clear()
      onUnauthenticated()
    }
    return Promise.reject(new ApiError(status, error.response?.data))
  },
)

export default api
