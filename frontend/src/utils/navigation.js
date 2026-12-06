// Role sidebars, following the wireframe surfaces in EXPERIENCE.md Information Architecture.
export const NAVIGATION = {
  donor: [
    { to: '/donor', label: 'Dashboard' },
    { to: '/donor/camps', label: 'Upcoming camps' },
    { to: '/donor/history', label: 'Donation history & SMS' },
    { to: '/donor/profile', label: 'Profile & consent' },
  ],
  sponsor: [
    { to: '/sponsor', label: 'Dashboard' },
    { to: '/sponsor/camps', label: 'Upcoming camps' },
    { to: '/sponsor/offers', label: 'My sponsorships' },
    { to: '/sponsor/profile', label: 'Organisation profile' },
  ],
  hospital_requester: [
    { to: '/hospital', label: 'Dashboard' },
    { to: '/hospital/requests/new', label: 'Request blood' },
    { to: '/hospital/requests', label: 'Track requests' },
    { to: '/hospital/stock', label: 'Blood stock' },
  ],
  technician: [
    { to: '/technician', label: 'Dashboard' },
    { to: '/technician/donations', label: 'Donation & screening' },
    { to: '/technician/units', label: 'Blood units' },
    { to: '/technician/queue', label: 'Request queue' },
    { to: '/technician/issues', label: 'Issue units' },
    { to: '/technician/deferrals', label: 'Deferrals' },
  ],
  medical_officer: [
    { to: '/moic', label: 'Dashboard' },
    { to: '/moic/donors', label: 'Donor records' },
    { to: '/moic/candidates', label: 'Find candidate donors' },
    { to: '/moic/campaigns', label: 'Call-up campaigns' },
    { to: '/moic/camps', label: 'Approve camps' },
  ],
  camp_manager: [
    { to: '/camp-manager', label: 'Dashboard' },
    { to: '/camp-manager/camps', label: 'Plan camps' },
    { to: '/camp-manager/registrations', label: 'Registrations' },
    { to: '/camp-manager/notices', label: 'Camp SMS (simulated)' },
    { to: '/camp-manager/sponsors', label: 'Sponsors' },
  ],
  bank_manager: [
    { to: '/manager', label: 'Dashboard' },
    { to: '/manager/inventory', label: 'Inventory' },
    { to: '/manager/requests', label: 'Hospital requests' },
    { to: '/manager/camps', label: 'Camps' },
  ],
  admin: [
    { to: '/admin', label: 'Dashboard' },
    { to: '/admin/users', label: 'Users' },
    { to: '/admin/institutions', label: 'Banks & hospitals' },
    { to: '/admin/rules', label: 'Rule settings' },
    { to: '/admin/audit', label: 'Audit log' },
  ],
}
