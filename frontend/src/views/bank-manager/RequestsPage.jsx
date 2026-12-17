import { useState } from "react";
import FormField from "../../components/FormField";
import Pagination from "../../components/Pagination";
import { BloodGroupChip, EmptyState, PageHeader, SkeletonRows, StatusBadge } from "../../components/ui";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { changePriority, listBloodRequests } from "../../services/bankManager.service";
import { apiError } from "../../services/admin.service";
import { COMPONENTS, REQUEST_STATUSES, URGENCIES } from "../../utils/schema";
import { formatMinutes } from "./format";
import PriorityModal from "./PriorityModal";
import "./bank-manager.css";

const QUEUE_STATUSES = ["submitted", "under_review", "waiting_for_stock", "partially_reserved", "reserved", "partially_issued"];

/** Manager › Hospital requests (FR-28, FR-29): the queue in order, and the ONLY place to change priority. */
export default function RequestsPage() {
  const toast = useToast();
  const [filters, setFilters] = useState({ view: "queue", urgency: "", status: "", page: 1 });
  const [reload, setReload] = useState(0);
  const [editing, setEditing] = useState(null);
  const result = useLoader(() => listBloodRequests(filters), JSON.stringify({ ...filters, reload }));
  const rows = result.data?.requests || [];
  const queue = filters.view === "queue";
  const set = (field) => (e) => setFilters((f) => ({ ...f, [field]: e.target.value, page: 1 }));

  const handlePriority = async (urgency, reason) => {
    try {
      await changePriority(editing.id, { urgency, reason });
      toast.success("Priority changed", `Request #${editing.id} is now ${URGENCIES[urgency].label.toLowerCase()} priority.`);
      setEditing(null);
      setReload((n) => n + 1);
      return true;
    } catch (err) {
      toast.error("Could not change priority", apiError(err).message);
      return false;
    }
  };

  return (
    <>
      <PageHeader icon="activity" title="Hospital requests"
        description="High priority first, then the longest waiting. Requests never show patient details. Changing priority needs a reason and is recorded." />

      <div className="segmented" role="tablist" aria-label="Which requests">
        {[["queue", "Queue"], ["all", "All requests"]].map(([value, label]) => (
          <button key={value} type="button" role="tab" aria-selected={filters.view === value}
            className={`segmented__item${filters.view === value ? " is-active" : ""}`}
            onClick={() => setFilters({ view: value, urgency: "", status: "", page: 1 })}>
            {label}
          </button>
        ))}
      </div>

      <div className="toolbar">
        <FormField label="Priority" name="urgency" as="select" placeholder="All priorities"
          options={Object.entries(URGENCIES).map(([value, u]) => ({ value, label: u.label }))} value={filters.urgency} onChange={set("urgency")} />
        <FormField label="Status" name="status" as="select" placeholder="All statuses"
          options={Object.entries(REQUEST_STATUSES).filter(([v]) => !queue || QUEUE_STATUSES.includes(v)).map(([value, s]) => ({ value, label: s.label }))}
          value={filters.status} onChange={set("status")} />
      </div>

      {result.error && (
        <p className="alert alert--error" role="alert"><strong>Could not load requests.</strong> {apiError(result.error).message}</p>
      )}

      <div className={`table-wrap${result.loading ? " is-loading" : ""}`} aria-busy={result.loading}>
        <table className="data-table">
          <thead>
            <tr>
              {queue && <th scope="col">#</th>}
              <th scope="col">Priority</th>
              <th scope="col">Request</th>
              <th scope="col">Hospital</th>
              <th scope="col" className="num">Units</th>
              <th scope="col">Status</th>
              <th scope="col">Waiting</th>
              <th scope="col"><span className="visually-hidden">Actions</span></th>
            </tr>
          </thead>
          <tbody>
            {result.loading && !result.data && <SkeletonRows rows={5} cols={queue ? 8 : 7} />}
            {rows.map((r) => (
              <tr key={r.id}>
                {queue && <td><strong>{r.queuePosition}</strong></td>}
                <td><StatusBadge kind="urgency" value={r.urgency} /></td>
                <td>
                  <span className="request-cell">
                    <BloodGroupChip group={r.bloodGroup} />
                    <span>
                      {COMPONENTS[r.componentType]}
                      <span className="muted">#{r.id}{r.ward ? ` · ${r.ward}` : ""}{r.referenceCode ? ` · ${r.referenceCode}` : ""}</span>
                    </span>
                  </span>
                </td>
                <td>{r.hospitalName}</td>
                <td className="num">
                  <span className="qty" title="requested / reserved / issued">
                    {r.quantityRequested}
                    <span className="muted qty__detail">
                      {[r.quantityReserved && `${r.quantityReserved} reserved`, r.quantityIssued && `${r.quantityIssued} issued`, `${r.quantityRemaining} left`]
                        .filter(Boolean).join(" · ")}
                    </span>
                  </span>
                </td>
                <td><StatusBadge kind="request" value={r.status} /></td>
                <td style={{ whiteSpace: "nowrap" }}>{formatMinutes(r.waitingMinutes)}</td>
                <td>
                  {QUEUE_STATUSES.includes(r.status) && (
                    <button type="button" className="btn btn--ghost btn--sm" onClick={() => setEditing(r)}>
                      Change priority
                    </button>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {!result.loading && !rows.length && !result.error && (
          <EmptyState icon="check-circle" title={queue ? "The queue is empty" : "No requests yet"}
            text="Requests from linked hospitals appear here." />
        )}
      </div>

      {result.data?.meta && (
        <Pagination page={result.data.meta.page} pages={result.data.meta.pages} total={result.data.meta.total} noun="requests"
          onChange={(page) => setFilters((f) => ({ ...f, page }))} />
      )}

      {editing && <PriorityModal request={editing} onConfirm={handlePriority} onClose={() => setEditing(null)} />}
    </>
  );
}
