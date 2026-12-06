// Keep in sync with backend/lib/bbms/vocabulary.rb.
export const BLOOD_GROUPS = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
export const COMPONENTS = ['WholeBlood', 'RedCells', 'Platelets', 'Plasma']
export const COMPONENT_LABELS = { WholeBlood: 'Whole blood', RedCells: 'Red cells', Platelets: 'Platelets', Plasma: 'Plasma' }
export const URGENCIES = ['High', 'Standard']

// Status → visual tone. Text is always shown too (never colour-only).
const TONES = {
  success: ['Available', 'Passed', 'Published', 'Fulfilled', 'Accepted', 'Confirmed', 'SimulatedDelivered', 'Completed', 'Attended', 'Replied', 'Issued'],
  warning: ['Reserved', 'PartiallyReserved', 'PartiallyIssued', 'PendingApproval', 'WaitingForStock', 'UnderReview', 'Proposed', 'PendingConfirmation', 'CancellationRequested', 'Queued', 'High', 'Draft', 'Submitted', 'Active'],
  danger: ['Failed', 'Quarantined', 'Discarded', 'Expired', 'Rejected', 'Cancelled', 'Declined', 'Withdrawn', 'Suppressed', 'ClosedPartiallyFulfilled', 'denied', 'NoShow', 'Abandoned'],
}
export function toneFor(status) {
  if (status === 'PendingScreening' || status === 'Pending') return 'neutral'
  return Object.keys(TONES).find((t) => TONES[t].includes(status)) || 'neutral'
}

// Human labels for CamelCase states.
export const humanize = (s) => (s ? String(s).replace(/([a-z])([A-Z])/g, '$1 $2').replace(/_/g, ' ') : '—')
