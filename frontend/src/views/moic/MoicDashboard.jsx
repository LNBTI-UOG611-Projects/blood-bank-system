import ErrorAlert from '../../components/ErrorAlert.jsx'
import Loading from '../../components/Loading.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatGrid from '../../components/StatGrid.jsx'
import { useApi } from '../../controllers/useApi.js'
import { dashboard } from '../../services/bbms.service.js'

export default function MoicDashboard() {
  const { data, error, loading, loadedAt } = useApi(dashboard)
  if (loading && !data) return <Loading />
  return (
    <>
      <PageHeader title="Medical Officer dashboard" updatedAt={loadedAt} />
      <ErrorAlert error={error} />
      {data && (
        <StatGrid items={[
          { label: 'Camps awaiting approval', value: data.camps_pending_approval },
          { label: 'Donor records', value: data.donors },
          { label: 'Open call-up campaigns', value: data.campaigns_open },
          { label: 'Available units', value: data.stock.total_available, hint: `${data.stock.low_stock.length} red-cell group(s) low` },
        ]} />
      )}
    </>
  )
}
