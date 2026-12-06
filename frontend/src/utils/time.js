// PRD A-6: UTC is stored; everything is displayed in Asia/Colombo.
const fmt = new Intl.DateTimeFormat('en-GB', { timeZone: 'Asia/Colombo', dateStyle: 'medium', timeStyle: 'short' })
const dateOnly = new Intl.DateTimeFormat('en-GB', { timeZone: 'Asia/Colombo', dateStyle: 'medium' })

export const formatDateTime = (v) => (v ? fmt.format(new Date(v)) : '—')
export const formatDate = (v) => (v ? dateOnly.format(new Date(v)) : '—')

export function minutesUntil(v, now = Date.now()) {
  return Math.round((new Date(v).getTime() - now) / 60000)
}

// For <input type="datetime-local"> values.
export function toLocalInput(date) {
  const d = new Date(date)
  const pad = (n) => String(n).padStart(2, '0')
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`
}
