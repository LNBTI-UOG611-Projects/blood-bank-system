import { Button, Dialog, DialogActions, DialogContent, DialogTitle, FormControlLabel, Stack, Switch } from '@mui/material'
import { useState } from 'react'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import Notice from '../../components/Notice.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { donors } from '../../services/bbms.service.js'
import { BLOOD_GROUPS } from '../../utils/vocabulary.js'
import { formatDate } from '../../utils/time.js'

/** FR-07: Medical Officer maintains permitted donor master/contact fields. */
export default function DonorRecords() {
  const [q, setQ] = useState('')
  const list = useApi(() => donors.list({ q }), [q])
  const m = useMutation()
  const [editing, setEditing] = useState(null)
  const set = (k, v) => setEditing((d) => ({ ...d, [k]: v }))

  const save = async () => {
    const { id, display_name, blood_group, phone, email, district, communication_preference, do_not_contact, callup_suppressed } = editing
    const body = { display_name, blood_group, phone, email, district, communication_preference, do_not_contact, callup_suppressed }
    const ok = await m.run(() => (id ? donors.update(id, body) : donors.create(body)), 'Donor record saved.')
    if (ok) { setEditing(null); list.reload() }
  }

  return (
    <>
      <PageHeader title="Donor records" actions={<Button variant="contained" onClick={() => setEditing({ communication_preference: 'sms' })}>Add donor</Button>} />
      <Stack sx={{ maxWidth: 360, mb: 4 }}><FormField name="q" label="Search name or phone" value={q} onChange={(_, v) => setQ(v)} /></Stack>
      <ErrorAlert error={list.error} />
      <Notice message={m.notice} />
      <DataTable rows={list.data}
        columns={[
          { key: 'display_name', label: 'Donor' },
          { key: 'blood_group', label: 'Group' },
          { key: 'phone', label: 'Phone' },
          { key: 'last', label: 'Last donation', render: (d) => formatDate(d.last_donation_at) },
          { key: 'sup', label: 'Call-up status', render: (d) => d.suppression_reason || 'Contactable' },
          { key: 'a', label: '', render: (d) => <Button size="small" onClick={() => setEditing(d)}>Edit</Button> },
        ]} />
      <Dialog open={Boolean(editing)} onClose={() => setEditing(null)} fullWidth maxWidth="sm" aria-labelledby="donor-title">
        <DialogTitle id="donor-title">{editing?.id ? 'Edit donor' : 'Add donor (synthetic)'}</DialogTitle>
        <DialogContent>
          {editing && (
            <Stack spacing={3} sx={{ mt: 1 }}>
              <FormField name="display_name" label="Name" value={editing.display_name} onChange={set} errors={m.error?.fields} />
              <FormField name="blood_group" label="Blood group" value={editing.blood_group} onChange={set} options={BLOOD_GROUPS} />
              <FormField name="phone" label="Phone" value={editing.phone} onChange={set} />
              <FormField name="email" label="Email" value={editing.email} onChange={set} />
              <FormField name="district" label="District" value={editing.district} onChange={set} />
              <FormControlLabel control={<Switch checked={Boolean(editing.callup_suppressed)} onChange={(e) => set('callup_suppressed', e.target.checked)} />} label="Suppress call-ups" />
              <FormControlLabel control={<Switch checked={Boolean(editing.do_not_contact)} onChange={(e) => set('do_not_contact', e.target.checked)} />} label="Do not contact" />
              <ErrorAlert error={m.error} />
            </Stack>
          )}
        </DialogContent>
        <DialogActions>
          <Button onClick={() => setEditing(null)} color="inherit">Cancel</Button>
          <Button variant="contained" onClick={save} disabled={m.busy}>Save</Button>
        </DialogActions>
      </Dialog>
    </>
  )
}
