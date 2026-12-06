import ErrorAlert from '../../components/ErrorAlert.jsx'
import Loading from '../../components/Loading.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatGrid from '../../components/StatGrid.jsx'
import { useApi } from '../../controllers/useApi.js'
import { dashboard } from '../../services/bbms.service.js'
import { formatDateTime } from '../../utils/time.js'

export default function CampManagerDashboard() {
  const { data, error, loading, loadedAt } = useApi(dashboard)
  if (loading && !data) return <Loading />
  const by = data?.camps_by_status || {}
  return (
    <>
      <PageHeader title="Camp manager dashboard" updatedAt={loadedAt} />
      <ErrorAlert error={error} />
      <StatGrid items={[
        { label: 'Draft camps', value: by.Draft || 0 },
        { label: 'Awaiting approval', value: by.PendingApproval || 0 },
        { label: 'Published camps', value: by.Published || 0 },
        { label: 'Sponsor offers to review', value: data?.offers_proposed },
        { label: 'Next camp', value: data?.next_camp?.name || '—', hint: data?.next_camp && formatDateTime(data.next_camp.starts_at) },
      ]} />
    </>
  )
}
