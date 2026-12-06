import { Button, Paper, Stack, Typography } from '@mui/material'
import { useState } from 'react'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import Notice from '../../components/Notice.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { admin } from '../../services/bbms.service.js'

export default function Institutions() {
  const list = useApi(() => admin.institutions())
  const m = useMutation()
  const [form, setForm] = useState({ kind: 'hospital' })
  const [link, setLink] = useState({})
  const banks = (list.data || []).filter((i) => i.kind === 'blood_bank')
  const hospitals = (list.data || []).filter((i) => i.kind === 'hospital')
  const name = (id) => list.data?.find((i) => i.id === id)?.name

  const create = async () => {
    if (await m.run(() => admin.createInstitution(form), 'Institution created.')) { setForm({ kind: 'hospital' }); list.reload() }
  }
  const addLink = async () => {
    if (await m.run(() => admin.link(link.bank, link.hospital), 'Service relationship saved.')) list.reload()
  }

  return (
    <>
      <PageHeader title="Banks & hospitals" />
      <ErrorAlert error={list.error || m.error} />
      <Notice message={m.notice} />
      <DataTable rows={list.data}
        columns={[
          { key: 'name', label: 'Name' },
          { key: 'kind', label: 'Type', render: (i) => (i.kind === 'blood_bank' ? 'Blood bank' : 'Hospital') },
          { key: 'district', label: 'District' },
          {
            key: 'links', label: 'Service relationships', render: (i) => (i.kind === 'blood_bank'
              ? i.served_hospital_ids.map(name).join(', ')
              : i.serving_bank_ids.map(name).join(', ')) || '—',
          },
          {
            key: 'a', label: '', render: (i) => (
              <Button size="small" onClick={async () => { await m.run(() => admin.updateInstitution(i.id, { active: !i.active })); list.reload() }}>
                {i.active ? 'Deactivate' : 'Activate'}
              </Button>
            ),
          },
        ]} />
      <Stack direction={{ xs: 'column', md: 'row' }} spacing={5} sx={{ mt: 6 }}>
        <Paper sx={{ p: 5, flex: 1 }}>
          <Typography variant="h2" sx={{ mb: 3 }}>Add institution</Typography>
          <Stack spacing={3}>
            <FormField name="kind" label="Type" value={form.kind} onChange={(k, v) => setForm((f) => ({ ...f, [k]: v }))}
              options={[{ value: 'hospital', label: 'Hospital' }, { value: 'blood_bank', label: 'Blood bank' }]} />
            <FormField name="name" label="Name (synthetic)" value={form.name} onChange={(k, v) => setForm((f) => ({ ...f, [k]: v }))} errors={m.error?.fields} />
            <FormField name="district" label="District" value={form.district} onChange={(k, v) => setForm((f) => ({ ...f, [k]: v }))} />
            <Button variant="contained" onClick={create}>Create</Button>
          </Stack>
        </Paper>
        <Paper sx={{ p: 5, flex: 1 }}>
          <Typography variant="h2" sx={{ mb: 3 }}>Authorise service relationship</Typography>
          <Stack spacing={3}>
            <FormField name="bank" label="Blood bank" value={link.bank} onChange={(k, v) => setLink((l) => ({ ...l, [k]: v }))} options={banks.map((b) => ({ value: b.id, label: b.name }))} />
            <FormField name="hospital" label="Hospital" value={link.hospital} onChange={(k, v) => setLink((l) => ({ ...l, [k]: v }))} options={hospitals.map((h) => ({ value: h.id, label: h.name }))} />
            <Button variant="contained" onClick={addLink} disabled={!link.bank || !link.hospital}>Save relationship</Button>
          </Stack>
        </Paper>
      </Stack>
    </>
  )
}
