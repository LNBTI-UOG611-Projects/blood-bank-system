import { Stack } from '@mui/material'
import { useState } from 'react'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import FormField from '../../components/FormField.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StockTable from '../../components/StockTable.jsx'
import { useApi } from '../../controllers/useApi.js'
import { stock } from '../../services/bbms.service.js'

export default function HospitalStock() {
  const banks = useApi(() => stock.banks())
  const [bank, setBank] = useState('')
  const bankId = bank || banks.data?.[0]?.id
  const agg = useApi(() => (bankId ? stock.show({ blood_bank_id: bankId }) : Promise.resolve(null)), [bankId])
  return (
    <>
      <PageHeader title="Blood stock" subtitle="Aggregate synthetic counts for your assigned bank." updatedAt={agg.data?.last_updated_at} />
      <Stack sx={{ maxWidth: 360, mb: 4 }}>
        <FormField name="bank" label="Blood bank" value={bankId} onChange={(_, v) => setBank(v)}
          options={(banks.data || []).map((b) => ({ value: b.id, label: b.name }))} />
      </Stack>
      <ErrorAlert error={agg.error} />
      {agg.data && <StockTable rows={agg.data.rows} showWarnings={false} />}
    </>
  )
}
