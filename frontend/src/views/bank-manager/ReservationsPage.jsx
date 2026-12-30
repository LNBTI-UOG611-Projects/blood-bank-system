import { useState } from "react";
import Pagination from "../../components/Pagination";
import ReasonModal from "../../components/ReasonModal";
import { BloodGroupChip, EmptyState, PageHeader, SkeletonRows, StatusBadge } from "../../components/ui";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { listReservations, releaseReservation } from "../../services/bankManager.service";
import { apiError } from "../../services/admin.service";
import { COMPONENTS, RESERVATION_STATUSES } from "../../utils/schema";
import { formatDateTime } from "../../utils/format";
import "./bank-manager.css";

/** Manager › Reservations (FR-31, FR-33): units held for requests, and the manager's justified release. */
export default function ReservationsPage() {
  const toast = useToast();
  const [filters, setFilters] = useState({ status: "active", page: 1 });
  const [reload, setReload] = useState(0);
  const [releasing, setReleasing] = useState(null);
  const result = useLoader(() => listReservations(filters), JSON.stringify({ ...filters, reload }));
  const rows = result.data?.reservations || [];
  const active = filters.status === "active";

  const handleRelease = async (reason) => {
    try {
      const done = await releaseReservation(releasing.id, reason);
      const back = done.unit.status === "available" ? "is back in stock" : `is now ${done.unit.status}`;
      toast.success("Reservation released", `${done.unit.unitCode} ${back}.`);
      setReleasing(null);
      setReload((n) => n + 1);
      return true;
    } catch (err) {
      toast.error("Could not release", apiError(err).message);
      return false;
    }
  };

  return (
    <>
      <PageHeader icon="lock" title="Reservations"
        description="Units held for a request for a short time (set by the Admin in Rule settings). You can release a valid, unissued reservation with a reason; the unit goes back to stock only if it is still valid." />

      <div className="segmented" role="tablist" aria-label="Reservation status">
        {Object.entries(RESERVATION_STATUSES).map(([value, s]) => (
          <button key={value} type="button" role="tab" aria-selected={filters.status === value}
            className={`segmented__item${filters.status === value ? " is-active" : ""}`}
            onClick={() => setFilters({ status: value, page: 1 })}>
            {s.label}
          </button>
        ))}
      </div>

      {result.error && (
        <p className="alert alert--error" role="alert"><strong>Could not load reservations.</strong> {apiError(result.error).message}</p>
      )}

      <div className={`table-wrap${result.loading ? " is-loading" : ""}`} aria-busy={result.loading}>
        <table className="data-table">
          <thead>
            <tr>
              <th scope="col">Unit</th>
              <th scope="col">For request</th>
              <th scope="col">Reserved</th>
              <th scope="col">{active ? "Time left" : "Status"}</th>
              {!active && <th scope="col">Reason</th>}
              {active && <th scope="col"><span className="visually-hidden">Actions</span></th>}
            </tr>
          </thead>
          <tbody>
            {result.loading && !result.data && <SkeletonRows rows={4} cols={5} />}
            {rows.map((r) => (
              <tr key={r.id}>
                <td>
                  <span className="request-cell">
                    <BloodGroupChip group={r.unit.bloodGroup} />
                    <span><code>{r.unit.unitCode}</code><span className="muted">{COMPONENTS[r.unit.componentType]}</span></span>
                  </span>
                </td>
                <td>
                  #{r.request.id}{r.request.referenceCode ? ` · ${r.request.referenceCode}` : ""} · {r.request.hospitalName}
                  <span className="muted">
                    <StatusBadge kind="urgency" value={r.request.urgency} /> <StatusBadge kind="request" value={r.request.status} />
                  </span>
                </td>
                <td style={{ whiteSpace: "nowrap" }}>
                  {formatDateTime(r.reservedAt)}
                  <span className="muted">by {r.reservedByName}</span>
                </td>
                <td>
                  {active ? (
                    <span className={`badge badge--${r.minutesLeft <= 10 ? "amber" : "blue"}`}>
                      {r.minutesLeft > 0 ? `${r.minutesLeft} min` : "Time is up"}
                    </span>
                  ) : (
                    <StatusBadge kind="reservation" value={r.status} />
                  )}
                </td>
                {!active && <td>{r.releaseReason || <span className="muted">—</span>}</td>}
                {active && (
                  <td>
                    <button type="button" className="btn btn--ghost btn--sm" onClick={() => setReleasing(r)}>Release</button>
                  </td>
                )}
              </tr>
            ))}
          </tbody>
        </table>
        {!result.loading && !rows.length && !result.error && (
          <EmptyState icon="lock" title={`No ${RESERVATION_STATUSES[filters.status].label.toLowerCase()} reservations`}
            text="Technicians reserve units for hospital requests." />
        )}
      </div>

      {result.data?.meta && (
        <Pagination page={result.data.meta.page} pages={result.data.meta.pages} total={result.data.meta.total} noun="reservations"
          onChange={(page) => setFilters((f) => ({ ...f, page }))} />
      )}

      {releasing && (
        <ReasonModal title={`Release ${releasing.unit.unitCode}?`}
          description={`It is held for request #${releasing.request.id} (${releasing.request.hospitalName}). The unit returns to stock only if it is still screened and unexpired.`}
          confirmLabel="Release reservation" onConfirm={handleRelease} onClose={() => setReleasing(null)} />
      )}
    </>
  );
}
