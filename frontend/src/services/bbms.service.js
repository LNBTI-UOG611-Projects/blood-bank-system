import api from './api.js'

// One thin function per Rails endpoint (backend/config/routes.rb).
const get = (url, params) => api.get(url, { params }).then((r) => r.data)
const post = (url, body, config) => api.post(url, body, config).then((r) => r.data)
const patch = (url, body) => api.patch(url, body).then((r) => r.data)
const del = (url) => api.delete(url).then((r) => r.data)

export const dashboard = () => get('/dashboard')
export const publicBloodBanks = () => get('/public/blood_banks')

// Donor / sponsor self-service
export const me = {
  donor: () => get('/me/donor'),
  updateDonor: (donor) => patch('/me/donor', { donor }),
  donations: () => get('/me/donations'),
  messages: () => get('/me/messages'),
  respond: (id, response) => post(`/me/messages/${id}/respond`, { response }),
  registrations: () => get('/me/registrations'),
  sponsor: () => get('/me/sponsor'),
  updateSponsor: (sponsor) => patch('/me/sponsor', { sponsor }),
}

export const camps = {
  list: (params) => get('/camps', params),
  show: (id) => get(`/camps/${id}`),
  create: (camp) => post('/camps', { camp }),
  update: (id, camp) => patch(`/camps/${id}`, { camp }),
  action: (id, action, body = {}) => post(`/camps/${id}/${action}`, body),
  registrations: (id) => get(`/camps/${id}/registrations`),
  register: (id) => post(`/camps/${id}/register`),
  unregister: (id) => del(`/camps/${id}/register`),
  markAttendance: (id, regId, status) => api.patch(`/camps/${id}/registrations/${regId}`, { status }).then((r) => r.data),
}

export const offers = {
  list: (params) => get('/sponsorship_offers', params),
  show: (id) => get(`/sponsorship_offers/${id}`),
  create: (offer) => post('/sponsorship_offers', { offer }),
  action: (id, action, body = {}) => post(`/sponsorship_offers/${id}/${action}`, body),
}

export const donors = {
  list: (params) => get('/donors', params),
  show: (id) => get(`/donors/${id}`),
  create: (donor) => post('/donors', { donor }),
  update: (id, donor) => patch(`/donors/${id}`, { donor }),
  defer: (id, deferral) => post(`/donors/${id}/defer`, { deferral }),
}

export const donations = {
  list: () => get('/donations'),
  create: (donation) => post('/donations', { donation }),
  screening: (id, body) => post(`/donations/${id}/screening`, body),
}

export const units = {
  list: (params) => get('/blood_units', params),
  show: (id) => get(`/blood_units/${id}`),
  create: (unit) => post('/blood_units', { unit }),
  action: (id, action, reason) => post(`/blood_units/${id}/${action}`, { reason }),
}

export const stock = {
  show: (params) => get('/stock', params),
  banks: () => get('/stock/banks'),
}

export const requests = {
  list: (params) => get('/hospital_requests', params),
  show: (id) => get(`/hospital_requests/${id}`),
  // Idempotency-Key makes a retried submit the same logical request (FR-26, UX retries).
  create: (request, idempotencyKey) =>
    post('/hospital_requests', { request }, { headers: { 'Idempotency-Key': idempotencyKey } }),
  action: (id, action, body = {}) => post(`/hospital_requests/${id}/${action}`, body),
  candidates: (id) => get(`/hospital_requests/${id}/candidates`),
}

export const reservations = {
  release: (id, reason) => post(`/reservations/${id}/release`, { reason }),
}

export const issues = {
  list: (params) => get('/issues', params),
  initiate: (reservationId) => post('/issues', { reservation_id: reservationId }),
  confirm: (id) => post(`/issues/${id}/confirm`),
}

export const campaigns = {
  list: () => get('/campaigns'),
  show: (id) => get(`/campaigns/${id}`),
  candidates: (params) => get('/campaigns/candidates', params),
  create: (campaign) => post('/campaigns', { campaign }),
  confirm: (id, donorIds) => post(`/campaigns/${id}/confirm`, { donor_ids: donorIds }),
  dispatch: (id) => post(`/campaigns/${id}/dispatch`),
}

export const admin = {
  users: (params) => get('/admin/users', params),
  createUser: (user) => post('/admin/users', { user }),
  updateUser: (id, user) => patch(`/admin/users/${id}`, { user }),
  userAction: (id, action, body = {}) => post(`/admin/users/${id}/${action}`, body),
  institutions: () => get('/admin/institutions'),
  createInstitution: (institution) => post('/admin/institutions', { institution }),
  updateInstitution: (id, institution) => patch(`/admin/institutions/${id}`, { institution }),
  link: (bankId, hospitalId, active = true) => post(`/admin/institutions/${bankId}/link`, { hospital_id: hospitalId, active }),
  ruleSets: () => get('/admin/rule_sets'),
  createRuleSet: (rule_set) => post('/admin/rule_sets', { rule_set }),
  activateRuleSet: (id) => post(`/admin/rule_sets/${id}/activate`),
  audit: (params) => get('/admin/audit_events', params),
}
