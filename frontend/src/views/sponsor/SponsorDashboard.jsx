import ErrorAlert from '../../components/ErrorAlert.jsx'
import Loading from '../../components/Loading.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatGrid from '../../components/StatGrid.jsx'
import { useApi } from '../../controllers/useApi.js'
import { dashboard } from '../../services/bbms.service.js'

export default function SponsorDashboard() {
  const { data, error, loading, loadedAt } = useApi(dashboard)
  if (loading && !data) return <Loading />
  const by = data?.offers_by_status || {}
  return (
    <>
      <PageHeader title="Sponsor dashboard" subtitle="Non-monetary support only. No payments are recorded." updatedAt={loadedAt} />
      <ErrorAlert error={error} />
      <StatGrid items={[
        { label: 'Proposed offers', value: by.Proposed || 0 },
        { label: 'Accepted offers', value: by.Accepted || 0 },
        { label: 'Fulfilled offers', value: by.Fulfilled || 0 },
        { label: 'Upcoming camps', value: data?.upcoming_camps },
      ]} />
    </>
  )
}
