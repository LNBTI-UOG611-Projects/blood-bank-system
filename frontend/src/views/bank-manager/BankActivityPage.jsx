import { useState } from "react";
import FormField from "../../components/FormField";
import Pagination from "../../components/Pagination";
import { EmptyState, PageHeader, SkeletonRows } from "../../components/ui";
import useLoader from "../../controllers/useLoader";
import { listBankActivity } from "../../services/bankManager.service";
import { apiError } from "../../services/admin.service";
import { ROLES } from "../../utils/roles";
import { formatDateTime } from "../../utils/format";
import { PAGE_SIZE } from "../../utils/schema";
import "./bank-manager.css";

// Teammates: add a label here when your feature records a new action
const ACTION_LABELS = {
  "request.priority_changed": "Request priority changed",
  "reservation.released": "Reservation released",
  "audit.viewed": "Activity log opened",
  "auth.login": "Logged in",
  "auth.logout": "Logged out",
  "access.denied": "Blocked attempt",
};

const CATEGORIES = [
  { value: "request.", label: "Requests" },
  { value: "reservation.", label: "Reservations" },
  { value: "unit.", label: "Blood units" },
  { value: "auth.", label: "Logins & logouts" },
];

const OUTCOME_BADGE = { success: "badge--green", failure: "badge--amber", denied: "badge--red" };

/** Manager › Bank activity: what this bank's staff did (read-only, PRD §3). Opening it is recorded. */
export default function BankActivityPage() {
  const [filters, setFilters] = useState({ actionPrefix: "", page: 1 });
  const result = useLoader(() => listBankActivity({ ...filters, perPage: PAGE_SIZE }), JSON.stringify(filters));
  const events = result.data?.events || [];

  return (
    <>
      <PageHeader icon="shield" title="Bank activity"
        description="Recorded actions by the staff of your blood bank, newest first. Nobody can edit these records." />

      <div className="toolbar">
        <FormField label="Show" name="actionPrefix" as="select" options={CATEGORIES} placeholder="All activity"
          value={filters.actionPrefix} onChange={(e) => setFilters({ actionPrefix: e.target.value, page: 1 })} />
      </div>

      {result.error && (
        <p className="alert alert--error" role="alert"><strong>Could not load activity.</strong> {apiError(result.error).message}</p>
      )}

      <div className={`table-wrap${result.loading ? " is-loading" : ""}`} aria-busy={result.loading}>
        <table className="data-table">
          <thead>
            <tr>
              <th scope="col">When</th>
              <th scope="col">Who</th>
              <th scope="col">What</th>
              <th scope="col">Result</th>
              <th scope="col">Reason</th>
            </tr>
          </thead>
          <tbody>
            {result.loading && !result.data && <SkeletonRows rows={5} cols={5} />}
            {events.map((ev) => (
              <tr key={ev.id}>
                <td style={{ whiteSpace: "nowrap" }}>{formatDateTime(ev.createdAt)}</td>
                <td>
                  {ev.actor?.email || <span className="muted">—</span>}
                  {ev.actor && <span className="muted">{ROLES[ev.actor.role]?.label || ev.actor.role}</span>}
                </td>
                <td className="audit-action">
                  {ACTION_LABELS[ev.action] || ev.action}
                  {ev.entity && <span className="muted">{ev.entity.type} #{ev.entity.id}</span>}
                </td>
                <td><span className={`badge ${OUTCOME_BADGE[ev.outcome] || "badge--blue"}`}>{ev.outcome}</span></td>
                <td>{ev.reason || <span className="muted">—</span>}</td>
              </tr>
            ))}
          </tbody>
        </table>
        {!result.loading && !events.length && !result.error && (
          <EmptyState icon="shield" title="No activity yet" text="Actions by your bank's staff will appear here." />
        )}
      </div>

      {result.data?.meta && (
        <Pagination page={result.data.meta.page} pages={result.data.meta.pages} total={result.data.meta.total} noun="events"
          onChange={(page) => setFilters((f) => ({ ...f, page }))} />
      )}
    </>
  );
}
