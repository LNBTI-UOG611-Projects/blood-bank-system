// The eight v1 roles (PRD §2.2). UI navigation is a convenience only — Rails
// authorises every request (EXPERIENCE.md Foundation).
export const ROLES = Object.freeze({
  DONOR: 'donor',
  SPONSOR: 'sponsor',
  HOSPITAL_REQUESTER: 'hospital_requester',
  MEDICAL_OFFICER: 'medical_officer',
  TECHNICIAN: 'technician',
  CAMP_MANAGER: 'camp_manager',
  BANK_MANAGER: 'bank_manager',
  ADMIN: 'admin',
})

export const ROLE_LABELS = {
  donor: 'Donor',
  sponsor: 'Sponsor',
  hospital_requester: 'Hospital requester',
  medical_officer: 'Medical Officer In-Charge',
  technician: 'Blood bank technician',
  camp_manager: 'Camp manager',
  bank_manager: 'Blood bank manager',
  admin: 'Admin',
}

// URL segment for each role's area.
export const ROLE_HOME = {
  donor: '/donor',
  sponsor: '/sponsor',
  hospital_requester: '/hospital',
  medical_officer: '/moic',
  technician: '/technician',
  camp_manager: '/camp-manager',
  bank_manager: '/manager',
  admin: '/admin',
}
