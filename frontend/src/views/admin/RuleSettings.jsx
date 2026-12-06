import { Alert, Button, Paper, Stack, Typography } from '@mui/material'
import { useState } from 'react'
import ConfirmDialog from '../../components/ConfirmDialog.jsx'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import Notice from '../../components/Notice.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatusBadge from '../../components/StatusBadge.jsx'
import { useApi, useMutation } from '../../controllers/useApi.js'
import { admin } from '../../services/bbms.service.js'
import { formatDateTime } from '../../utils/time.js'

/** FR-45 (Should): versioned synthetic rule sets. Not clinical recommendations (A-5). */
export default function RuleSettings() {
  const list = useApi(() => admin.ruleSets())
  const m = useMutation()
  const [activating, setActivating] = useState(null)
  const [form, setForm] = useState({ version: '', label: '', json: '' })

  const startFrom = (r) => setForm({ version: `${r.version}-next`, label: r.label, json: JSON.stringify(r.values, null, 2) })
  const create = async () => {
    let values
    try {
      values = JSON.parse(form.json)
    } catch {
      m.setError({ code: 'VALIDATION_FAILED', message: 'Values must be valid JSON.' })
      return
    }
    if (await m.run(() => admin.createRuleSet({ version: form.version, label: form.label, values }), 'Rule set created (inactive).')) list.reload()
  }

  return (
    <>
      <PageHeader title="Rule settings" />
      <Alert severity="warning" sx={{ mb: 4 }}>Synthetic prototype values only — not clinical or institutional policy. Existing units keep the rule version they were created with.</Alert>
      <ErrorAlert error={list.error || m.error} />
      <Notice message={m.notice} />
      <DataTable rows={list.data}
        columns={[
          { key: 'version', label: 'Version' },
          { key: 'label', label: 'Label' },
          { key: 'active', label: 'Status', render: (r) => <StatusBadge status={r.active ? 'Active' : 'Draft'} label={r.active ? 'Active' : 'Inactive'} /> },
          { key: 'values', label: 'Values', render: (r) => <code style={{ fontSize: 11 }}>{JSON.stringify(r.values)}</code> },
          { key: 'activated_at', label: 'Activated', render: (r) => formatDateTime(r.activated_at) },
          {
            key: 'a', label: '', render: (r) => (
              <Stack direction="row" spacing={1}>
                <Button size="small" onClick={() => startFrom(r)}>Copy</Button>
                {!r.active && <Button size="small" variant="outlined" onClick={() => setActivating(r)}>Activate</Button>}
              </Stack>
            ),
          },
        ]} />
      <Paper sx={{ p: 5, mt: 6, maxWidth: 640 }}>
        <Typography variant="h2" sx={{ mb: 3 }}>New version</Typography>
        <Stack spacing={3}>
          <FormField name="version" label="Version" value={form.version} onChange={(k, v) => setForm((f) => ({ ...f, [k]: v }))} errors={m.error?.fields} />
          <FormField name="label" label="Label" value={form.label} onChange={(k, v) => setForm((f) => ({ ...f, [k]: v }))} />
          <FormField name="json" label="Values (JSON)" value={form.json} onChange={(k, v) => setForm((f) => ({ ...f, [k]: v }))} multiline minRows={8} slotProps={{ htmlInput: { style: { fontFamily: 'monospace' } } }} />
          <Button variant="contained" onClick={create} disabled={!form.version || !form.json}>Create inactive version</Button>
        </Stack>
      </Paper>
      <ConfirmDialog open={Boolean(activating)} title={`Activate ${activating?.version}?`}
        consequence="New units, candidate lists and campaigns will use this version. Existing records keep their version."
        confirmLabel="Activate" onClose={() => setActivating(null)}
        onConfirm={async () => { await admin.activateRuleSet(activating.id); list.reload() }} />
    </>
  )
}
