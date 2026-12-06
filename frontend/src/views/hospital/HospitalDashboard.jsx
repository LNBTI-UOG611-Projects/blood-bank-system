import ErrorAlert from '../../components/ErrorAlert.jsx'
import Loading from '../../components/Loading.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatGrid from '../../components/StatGrid.jsx'
import { useApi } from '../../controllers/useApi.js'
import { dashboard } from '../../services/bbms.service.js'

export default function HospitalDashboard() {
  const { data, error, loading, loadedAt } = useApi(dashboard)
  if (loading && !data) return <Loading />
  const by = data?.by_state || {}
  return (
    <>
      <PageHeader title="Hospital dashboard" updatedAt={loadedAt} />
      <ErrorAlert error={error} />
      <StatGrid items={[
        { label: 'Open requests', value: data?.open_requests },
        { label: 'Waiting for stock', value: by.WaitingForStock || 0 },
        { label: 'Partially issued', value: by.PartiallyIssued || 0 },
        { label: 'Fulfilled (30 days)', value: data?.fulfilled_30d },
      ]} />
    </>
  )
}
