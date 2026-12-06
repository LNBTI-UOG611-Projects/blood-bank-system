import ErrorAlert from '../../components/ErrorAlert.jsx'
import Loading from '../../components/Loading.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatGrid from '../../components/StatGrid.jsx'
import { useApi } from '../../controllers/useApi.js'
import { dashboard } from '../../services/bbms.service.js'

export default function TechnicianDashboard() {
  const { data, error, loading, loadedAt } = useApi(dashboard)
  if (loading && !data) return <Loading />
  return (
    <>
      <PageHeader title="Technician dashboard" updatedAt={loadedAt} />
      <ErrorAlert error={error} />
      {data && (
        <StatGrid items={[
          { label: 'Available units', value: data.stock.total_available, hint: `Rule set ${data.stock.rule_set || 'none — blocked'}` },
          { label: 'Near expiry', value: data.stock.near_expiry_count },
          { label: 'Open High requests', value: data.queue.open_high },
          { label: 'Open Standard requests', value: data.queue.open_standard },
          { label: 'Oldest waiting (min)', value: data.queue.oldest_waiting_minutes },
          { label: 'Issues awaiting confirmation', value: data.pending_issues },
          { label: 'Units pending screening', value: data.pending_screening },
          { label: 'Donations today', value: data.donations_today },
        ]} />
      )}
    </>
  )
}
