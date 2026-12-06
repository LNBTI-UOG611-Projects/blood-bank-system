import { Typography } from '@mui/material'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StockTable from '../../components/StockTable.jsx'
import { useApi } from '../../controllers/useApi.js'
import { stock } from '../../services/bbms.service.js'
import { formatDateTime } from '../../utils/time.js'
import BloodUnits from '../technician/BloodUnits.jsx'

export default function Inventory() {
  const s = useApi(() => stock.show())
  return (
    <>
      <PageHeader title="Inventory" subtitle={s.data && `Rule set ${s.data.rule_set || 'none (all units blocked)'} · low-stock threshold ${s.data.low_stock_threshold}`} updatedAt={s.data?.last_updated_at} />
      <ErrorAlert error={s.error} />
      {s.data && <StockTable rows={s.data.rows} />}
      <Typography variant="h2" sx={{ mt: 8, mb: 3 }}>Near expiry</Typography>
      <DataTable rows={s.data?.near_expiry} empty="No available unit is near expiry."
        columns={[
          { key: 'unit_code', label: 'Unit' },
          { key: 'blood_group', label: 'Group' },
          { key: 'component', label: 'Component' },
          { key: 'expires_at', label: 'Expires', render: (u) => formatDateTime(u.expires_at) },
        ]} />
      <div style={{ marginTop: 32 }}><BloodUnits title="All units" /></div>
    </>
  )
}
