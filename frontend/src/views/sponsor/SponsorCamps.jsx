import { Button, Dialog, DialogActions, DialogContent, DialogTitle, Stack } from '@mui/material'
import { useState } from 'react'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import Notice from '../../components/Notice.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { camps, offers } from '../../services/bbms.service.js'
import { formatDateTime } from '../../utils/time.js'

export default function SponsorCamps() {
  const list = useApi(() => camps.list())
  const m = useMutation()
  const [camp, setCamp] = useState(null)
  const [form, setForm] = useState({})
  const set = (k, v) => setForm((f) => ({ ...f, [k]: v }))

  const submit = async () => {
    if (await m.run(() => offers.create({ ...form, camp_id: camp.id }), 'Offer submitted as Proposed.')) {
      setCamp(null)
      setForm({})
    }
  }

  return (
    <>
      <PageHeader title="Upcoming camps" subtitle="Offer non-monetary support to a published camp." />
      <ErrorAlert error={list.error} />
      <Notice message={m.notice} />
      <DataTable rows={list.data}
        columns={[
          { key: 'name', label: 'Camp' },
          { key: 'starts_at', label: 'Starts', render: (c) => formatDateTime(c.starts_at) },
          { key: 'location', label: 'Location' },
          { key: 'bank', label: 'Blood bank', render: (c) => c.blood_bank.name },
          { key: 'offer', label: '', render: (c) => <Button size="small" variant="outlined" onClick={() => setCamp(c)}>Offer support</Button> },
        ]} />
      <Dialog open={Boolean(camp)} onClose={() => setCamp(null)} fullWidth maxWidth="sm" aria-labelledby="offer-title">
        <DialogTitle id="offer-title">Offer support — {camp?.name}</DialogTitle>
        <DialogContent>
          <Stack spacing={3} sx={{ mt: 1 }}>
            <FormField name="description" label="What will you provide?" value={form.description} onChange={set} errors={m.error?.fields} multiline minRows={2} required />
            <FormField name="quantity_detail" label="Quantity (non-monetary)" value={form.quantity_detail} onChange={set} />
            <FormField name="delivery_detail" label="Delivery details" value={form.delivery_detail} onChange={set} />
            <ErrorAlert error={m.error} />
          </Stack>
        </DialogContent>
        <DialogActions>
          <Button onClick={() => setCamp(null)} color="inherit">Cancel</Button>
          <Button variant="contained" onClick={submit} disabled={m.busy}>Submit offer</Button>
        </DialogActions>
      </Dialog>
    </>
  )
}
