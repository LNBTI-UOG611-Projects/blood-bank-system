import { Alert, Button, Dialog, DialogActions, DialogContent, DialogTitle, Stack } from '@mui/material'
import { useState } from 'react'
import ConfirmDialog from '../../components/ConfirmDialog.jsx'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import Notice from '../../components/Notice.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { useAuth } from '../../controllers/useAuth.js'
import { admin } from '../../services/bbms.service.js'
import { ROLE_LABELS } from '../../utils/roles.js'

const STAFF = ['hospital_requester', 'medical_officer', 'technician', 'camp_manager', 'bank_manager', 'admin']

/** FR-02: provision/disable staff; role changes are audited and never self-applied. */
export default function Users() {
  const { user: me } = useAuth()
  const list = useApi(() => admin.users())
  const inst = useApi(() => admin.institutions())
  const m = useMutation()
  const [editing, setEditing] = useState(null)
  const [disabling, setDisabling] = useState(null)
  const [temp, setTemp] = useState(null)
  const set = (k, v) => setEditing((u) => ({ ...u, [k]: v }))

  const institutionsFor = (role) => (inst.data || []).filter((i) =>
    role === 'hospital_requester' ? i.kind === 'hospital' : ['medical_officer', 'technician', 'camp_manager', 'bank_manager'].includes(role) ? i.kind === 'blood_bank' : false)

  const save = async () => {
    const { id, email, full_name, role, institution_id, password } = editing
    const ok = await m.run(() => (id ? admin.updateUser(id, { full_name, role, institution_id }) : admin.createUser({ email, full_name, role, institution_id, password })), 'Account saved.')
    if (ok) { setEditing(null); list.reload() }
  }
  const reset = async (u) => {
    const r = await m.run(() => admin.userAction(u.id, 'reset_password'))
    if (r) setTemp({ user: u, password: r.temporary_password })
  }

  return (
    <>
      <PageHeader title="Users" actions={<Button variant="contained" onClick={() => setEditing({ role: 'technician' })}>Provision staff account</Button>} />
      <ErrorAlert error={list.error || m.error} />
      <Notice message={m.notice} />
      {temp && <Alert severity="warning" sx={{ mb: 3 }} onClose={() => setTemp(null)}>Temporary password for {temp.user.email}: <strong>{temp.password}</strong> — shown once. The old password was not revealed.</Alert>}
      <DataTable rows={list.data}
        columns={[
          { key: 'full_name', label: 'Name' },
          { key: 'email', label: 'Email' },
          { key: 'role', label: 'Role', render: (u) => ROLE_LABELS[u.role] },
          { key: 'inst', label: 'Institution', render: (u) => u.institution?.name || '—' },
          { key: 'active', label: 'Status', render: (u) => <StatusBadge status={u.active ? 'Active' : 'Disabled'} label={u.active ? 'Active' : 'Disabled'} /> },
          {
            key: 'a', label: '', render: (u) => u.id !== me.id && (
              <Stack direction="row" spacing={1}>
                {STAFF.includes(u.role) && <Button size="small" onClick={() => setEditing({ ...u, institution_id: u.institution?.id })}>Edit</Button>}
                <Button size="small" onClick={() => reset(u)}>Reset password</Button>
                {u.active
                  ? <Button size="small" color="error" onClick={() => setDisabling(u)}>Disable</Button>
                  : <Button size="small" onClick={async () => { await m.run(() => admin.userAction(u.id, 'enable'), 'Account enabled.'); list.reload() }}>Enable</Button>}
              </Stack>
            ),
          },
        ]} />
      <Dialog open={Boolean(editing)} onClose={() => setEditing(null)} fullWidth maxWidth="sm" aria-labelledby="user-title">
        <DialogTitle id="user-title">{editing?.id ? 'Edit account' : 'Provision staff account'}</DialogTitle>
        <DialogContent>
          {editing && (
            <Stack spacing={3} sx={{ mt: 1 }}>
              <FormField name="full_name" label="Full name" value={editing.full_name} onChange={set} errors={m.error?.fields} />
              {!editing.id && <FormField name="email" label="Email" value={editing.email} onChange={set} errors={m.error?.fields} />}
              {!editing.id && <FormField name="password" label="Initial password" type="password" value={editing.password} onChange={set} errors={m.error?.fields} />}
              <FormField name="role" label="Role" value={editing.role} onChange={set} options={STAFF.map((r) => ({ value: r, label: ROLE_LABELS[r] }))} />
              {editing.role !== 'admin' && (
                <FormField name="institution_id" label="Institution scope" value={editing.institution_id} onChange={set} errors={m.error?.fields}
                  options={institutionsFor(editing.role).map((i) => ({ value: i.id, label: i.name }))} />
              )}
              <ErrorAlert error={m.error} />
            </Stack>
          )}
        </DialogContent>
        <DialogActions>
          <Button onClick={() => setEditing(null)} color="inherit">Cancel</Button>
          <Button variant="contained" onClick={save} disabled={m.busy}>Save</Button>
        </DialogActions>
      </Dialog>
      <ConfirmDialog open={Boolean(disabling)} title={`Disable ${disabling?.email}?`} consequence="The account loses access on its next action. Existing sessions are revoked."
        requireReason destructive confirmLabel="Disable" onClose={() => setDisabling(null)}
        onConfirm={async (reason) => { await admin.userAction(disabling.id, 'disable', { reason }); list.reload() }} />
    </>
  )
}
