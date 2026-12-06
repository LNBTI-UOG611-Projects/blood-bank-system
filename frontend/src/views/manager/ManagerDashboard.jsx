import { Typography } from '@mui/material'
import DataTable from '../../components/DataTable.jsx'
import ErrorAlert from '../../components/ErrorAlert.jsx'
import Loading from '../../components/Loading.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatGrid from '../../components/StatGrid.jsx'
import { useApi } from '../../controllers/useApi.js'
import { dashboard } from '../../services/bbms.service.js'

/** FR-41: stock, warnings and queue from the same committed data as operations. */
export default function ManagerDashboard() {
  const { data, error, loading, loadedAt } = useApi(dashboard)
  if (loading && !data) return <Loading />
  return (
    <>
      <PageHeader title="Blood bank manager dashboard" updatedAt={loadedAt} />
      <ErrorAlert error={error} />
      {data && (
        <>
          <StatGrid items={[
            { label: 'Available units', value: data.stock.total_available },
            { label: 'Near expiry', value: data.stock.near_expiry_count },
            { label: 'Open High / Standard', value: `${data.queue.open_high} / ${data.queue.open_standard}` },
            { label: 'Oldest waiting (min)', value: data.queue.oldest_waiting_minutes },
            { label: 'Quarantined units', value: data.quarantined },
            { label: 'Discarded (30 days)', value: data.discarded_30d },
            { label: 'Issues awaiting confirmation', value: data.pending_issues },
            { label: 'Upcoming camps', value: data.camps_upcoming },
          ]} />
          <Typography variant="h2" sx={{ mb: 3 }}>Low red-cell stock</Typography>
          <DataTable rows={data.stock.low_stock.map((r) => ({ ...r, id: r.blood_group }))} empty="No red-cell group is below the synthetic threshold."
            columns={[{ key: 'blood_group', label: 'Blood group' }, { key: 'available', label: 'Available' }]} />
        </>
      )}
    </>
  )
}
