import ErrorAlert from '../../components/ErrorAlert.jsx'
import Loading from '../../components/Loading.jsx'
import PageHeader from '../../components/PageHeader.jsx'
import StatGrid from '../../components/StatGrid.jsx'
import { useApi } from '../../controllers/useApi.js'
import { dashboard } from '../../services/bbms.service.js'

export default function AdminDashboard() {
  const { data, error, loading, loadedAt } = useApi(dashboard)
  if (loading && !data) return <Loading />
  const total = Object.values(data?.users_by_role || {}).reduce((a, b) => a + b, 0)
  return (
    <>
      <PageHeader title="Admin dashboard" updatedAt={loadedAt} />
      <ErrorAlert error={error} />
      <StatGrid items={[
        { label: 'Accounts', value: total },
        { label: 'Disabled accounts', value: data?.disabled_users },
        { label: 'Blood banks / hospitals', value: `${data?.institutions?.blood_bank || 0} / ${data?.institutions?.hospital || 0}` },
        { label: 'Active rule set', value: data?.active_rule_set || 'None' },
        { label: 'Audit events (24h)', value: data?.audit_events_24h },
      ]} />
    </>
  )
}
