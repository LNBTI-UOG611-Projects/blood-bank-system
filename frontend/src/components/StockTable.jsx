import { Chip } from '@mui/material'
import { COMPONENT_LABELS } from '../utils/vocabulary.js'
import DataTable from './DataTable.jsx'

/** Aggregate stock using the shared availability predicate (FR-18). */
export default function StockTable({ rows, showWarnings = true }) {
  const visible = rows.filter((r) => r.available > 0 || (showWarnings && r.component === 'RedCells'))
  return (
    <DataTable
      caption="Available units by blood group and component (synthetic)"
      rowKey="key"
      rows={visible.map((r) => ({ ...r, key: `${r.blood_group}-${r.component}` }))}
      columns={[
        { key: 'blood_group', label: 'Blood group' },
        { key: 'component', label: 'Component', render: (r) => COMPONENT_LABELS[r.component] },
        { key: 'available', label: 'Available' },
        ...(showWarnings
          ? [{ key: 'low', label: 'Warning', render: (r) => (r.low_stock ? <Chip size="small" color="warning" label="Low stock" /> : '—') }]
          : []),
      ]}
    />
  )
}
