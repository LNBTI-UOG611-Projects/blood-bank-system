import { useState } from "react";
import { useSearchParams } from "react-router-dom";
import Checkbox from "../../components/Checkbox";
import FilterPanel from "../../components/FilterPanel";
import FormField from "../../components/FormField";
import Icon from "../../components/Icon";
import Pagination from "../../components/Pagination";
import { BloodGroupChip, Card, EmptyState, PageHeader, SkeletonRows, StatusBadge, StockTable } from "../../components/ui";
import useLoader from "../../controllers/useLoader";
import { getManagerDashboard, listBloodUnits } from "../../services/bankManager.service";
import { apiError } from "../../services/admin.service";
import { BLOOD_GROUPS, COMPONENTS, PAGE_SIZE, UNIT_STATUSES } from "../../utils/schema";
import { formatDateTime } from "../../utils/format";
import { printStockReport } from "./stockReport";
import { timeUntil } from "./format";
import "./bank-manager.css";

const EMPTY = { bloodGroup: "", componentType: "", status: "", expiring: false, q: "", page: 1 };

/** Manager › Inventory (FR-18): the stock table + every unit of the OWN bank. Read-only: technicians change units. */
export default function InventoryPage() {
  const [params] = useSearchParams();
  const [filters, setFilters] = useState({ ...EMPTY, expiring: params.get("expiring") === "1" });
  const dashboard = useLoader(getManagerDashboard, "inventory-stock");
  const units = useLoader(() => listBloodUnits({ ...filters, perPage: PAGE_SIZE }), JSON.stringify(filters));
  const rows = units.data?.units || [];
  const set = (field) => (e) =>
    setFilters((f) => ({ ...f, [field]: e.target.type === "checkbox" ? e.target.checked : e.target.value, page: 1 }));
  const filtered = JSON.stringify({ ...filters, page: 1 }) !== JSON.stringify(EMPTY);
  const extraSet = [filters.bloodGroup, filters.componentType, filters.status, filters.expiring].filter(Boolean).length;
  const stock = dashboard.data;
  const downloadReport = () => printStockReport({
    bankName: stock.bank.name,
    counts: stock.stock.counts,
    lowGroups: (stock.warnings.lowStock || []).map((w) => w.blood_group),
  });

  return (
    <>
      <PageHeader icon="droplet" title="Inventory"
        description="Units of your blood bank. Only screened, unexpired units count as available. Technicians register and change units; this page is read-only." />
      <Card title="Available units by group and component" icon="droplet" action={
        <button type="button" className="btn btn--ghost btn--sm" onClick={downloadReport} disabled={!stock}
          title="Opens the print window: choose Save as PDF">
          <Icon name="arrow-up" className="report-icon" /> Download report (PDF)
        </button>
      }>
        {dashboard.data ? (
          <StockTable counts={dashboard.data.stock.counts} lowGroups={(dashboard.data.warnings.lowStock || []).map((w) => w.blood_group)} />
        ) : (
          <table className="data-table"><tbody><SkeletonRows rows={4} cols={6} /></tbody></table>
        )}
      </Card>

      <h3 className="section-title">All units</h3>
      <FilterPanel active={extraSet}
        onClear={() => setFilters((f) => ({ ...EMPTY, q: f.q }))}
        search={<FormField label="Search unit code" name="q" type="search" icon="search" placeholder="e.g. CBB-0012"
          value={filters.q} onChange={set("q")} />}>
        <FormField label="Blood group" name="bloodGroup" as="select" placeholder="All groups"
          options={BLOOD_GROUPS.map((g) => ({ value: g, label: g }))} value={filters.bloodGroup} onChange={set("bloodGroup")} />
        <FormField label="Component" name="componentType" as="select" placeholder="All components"
          options={Object.entries(COMPONENTS).map(([value, label]) => ({ value, label }))} value={filters.componentType} onChange={set("componentType")} />
        <FormField label="Status" name="status" as="select" placeholder="All statuses"
          options={Object.entries(UNIT_STATUSES).map(([value, st]) => ({ value, label: st.label }))} value={filters.status} onChange={set("status")} />
        <Checkbox label="Expiring soon only" name="expiring" checked={filters.expiring} onChange={set("expiring")} />
      </FilterPanel>

      {units.error && (
        <p className="alert alert--error" role="alert"><strong>Could not load units.</strong> {apiError(units.error).message}</p>
      )}

      <div className={`table-wrap${units.loading ? " is-loading" : ""}`} aria-busy={units.loading}>
        <table className="data-table">
          <thead>
            <tr>
              <th scope="col">Unit code</th>
              <th scope="col">Group</th>
              <th scope="col">Component</th>
              <th scope="col">Expires</th>
              <th scope="col">Screening</th>
              <th scope="col">Status</th>
              <th scope="col">Location</th>
            </tr>
          </thead>
          <tbody>
            {units.loading && !units.data && <SkeletonRows rows={6} cols={7} />}
            {rows.map((u) => (
              <tr key={u.id}>
                <td style={{ whiteSpace: "nowrap" }}><code>{u.unitCode}</code></td>
                <td><BloodGroupChip group={u.bloodGroup} /></td>
                <td>{COMPONENTS[u.componentType]} <span className="muted">{u.volumeMl} ml</span></td>
                <td style={{ whiteSpace: "nowrap" }}>
                  {formatDateTime(u.expiresAt)}
                  {u.available && <span className="muted">{timeUntil(u.expiresAt)}</span>}
                </td>
                <td><StatusBadge kind="screening" value={u.screeningStatus} /></td>
                <td>
                  <StatusBadge kind="unit" value={u.status} />
                  {u.status === "available" && !u.available && <span className="muted">Past expiry</span>}
                </td>
                <td>{u.storageLocation || <span className="muted">—</span>}</td>
              </tr>
            ))}
          </tbody>
        </table>
        {!units.loading && !rows.length && !units.error && (
          <EmptyState icon="droplet" title={filtered ? "No units match these filters" : "No units yet"}
            text={filtered ? "Try another filter." : "Units appear here when technicians register them."} />
        )}
      </div>

      {units.data?.meta && (
        <Pagination page={units.data.meta.page} pages={units.data.meta.pages} total={units.data.meta.total} noun="units"
          onChange={(page) => setFilters((f) => ({ ...f, page }))} />
      )}
    </>
  );
}
