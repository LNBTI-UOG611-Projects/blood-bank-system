import ErrorAlert from '../../components/ErrorAlert.jsx'
import Loading from '../../components/Loading.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatGrid from '../../components/StatGrid.jsx'
import { useApi } from '../../controllers/useApi.js'
import { dashboard } from '../../services/bbms.service.js'
import { formatDate } from '../../utils/time.js'

export default function DonorDashboard() {
  const { data, error, loading, loadedAt } = useApi(dashboard)
  if (loading && !data) return <Loading />
  return (
    <>
      <PageHeader title="My dashboard" updatedAt={loadedAt} />
      <ErrorAlert error={error} />
      {data && (
        <StatGrid items={[
          { label: 'Last recorded donation', value: formatDate(data.last_donation_at) },
          { label: 'Recorded donations', value: data.donations },
          { label: 'Upcoming published camps', value: data.upcoming_camps },
          { label: 'Call-ups awaiting your reply', value: data.unread_callups, hint: 'Simulated SMS — not delivered' },
        ]} />
      )}
    </>
  )
}
