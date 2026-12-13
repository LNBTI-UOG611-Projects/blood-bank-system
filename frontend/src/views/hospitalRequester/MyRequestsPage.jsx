import { useMemo, useState } from "react";
import HospitalStatCard from "../../components/hospitalRequester/HospitalStatCard";
import RequestStatusBadge from "../../components/hospitalRequester/RequestStatusBadge";
import "./MyRequestsPage.css";

const OPEN_STATUSES = new Set([
  "submitted",
  "under_review",
  "waiting_for_stock",
  "partially_reserved",
  "reserved",
  "partially_issued",
  "cancellation_requested",
]);

const REQUESTS = [
  {
    id: "1046",
    submittedAt: "2026-12-13T08:40:00+05:30",
    neededBy: "2026-12-14T08:00:00+05:30",
    bloodGroup: "O-",
    componentLabel: "Red cells",
    quantityRequested: 2,
    quantityReserved: 0,
    quantityIssued: 0,
    quantityRemaining: 2,
    urgency: "high",
    status: "submitted",
    ward: "Ward 12",
    referenceCode: "WARD12-DEC",
    history: [{ status: "submitted", at: "2026-12-13T08:40:00+05:30" }],
  },
  {
    id: "1042",
    submittedAt: "2026-12-12T13:15:00+05:30",
    neededBy: "2026-12-13T18:00:00+05:30",
    bloodGroup: "A+",
    componentLabel: "Platelets",
    quantityRequested: 4,
    quantityReserved: 2,
    quantityIssued: 0,
    quantityRemaining: 2,
    urgency: "standard",
    status: "partially_reserved",
    ward: "ICU",
    referenceCode: "ICU-DEMO-8",
    history: [
      { status: "submitted", at: "2026-12-12T13:15:00+05:30" },
      { status: "under_review", at: "2026-12-12T14:10:00+05:30" },
      { status: "partially_reserved", at: "2026-12-13T09:30:00+05:30" },
    ],
  },
  {
    id: "1038",
    submittedAt: "2026-12-11T10:05:00+05:30",
    neededBy: "2026-12-12T12:00:00+05:30",
    bloodGroup: "B+",
    componentLabel: "Red cells",
    quantityRequested: 1,
    quantityReserved: 0,
    quantityIssued: 1,
    quantityRemaining: 0,
    urgency: "standard",
    status: "fulfilled",
    ward: "Ward 7",
    referenceCode: "WARD7-DEMO",
    history: [
      { status: "submitted", at: "2026-12-11T10:05:00+05:30" },
      { status: "reserved", at: "2026-12-11T14:20:00+05:30" },
      { status: "fulfilled", at: "2026-12-12T09:10:00+05:30" },
    ],
  },
  {
    id: "1031",
    submittedAt: "2026-12-09T09:00:00+05:30",
    neededBy: "2026-12-10T16:00:00+05:30",
    bloodGroup: "AB-",
    componentLabel: "Plasma",
    quantityRequested: 2,
    quantityReserved: 0,
    quantityIssued: 0,
    quantityRemaining: 2,
    urgency: "high",
    status: "rejected",
    ward: "Theatre",
    referenceCode: "THEATRE-DEMO",
    rejectionReason: "Request could not be fulfilled by the assigned bank.",
    history: [
      { status: "submitted", at: "2026-12-09T09:00:00+05:30" },
      { status: "under_review", at: "2026-12-09T10:30:00+05:30" },
      { status: "rejected", at: "2026-12-09T12:15:00+05:30" },
    ],
  },
];

const FILTERS = [
  { value: "all", label: "All" },
  { value: "open", label: "Open" },
  { value: "fulfilled", label: "Fulfilled" },
  { value: "rejected", label: "Rejected" },
];

function formatDate(value) {
  return new Intl.DateTimeFormat("en-GB", {
    day: "2-digit",
    month: "short",
    year: "numeric",
  }).format(new Date(value));
}

function statusLabel(status) {
  return status
    .split("_")
    .map((word) => word.charAt(0).toUpperCase() + word.slice(1))
    .join(" ");
}

export default function MyRequestsPage() {
  const [requests, setRequests] = useState(REQUESTS);
  const [query, setQuery] = useState("");
  const [filter, setFilter] = useState("all");
  const [selectedId, setSelectedId] = useState(REQUESTS[0].id);
  const [cancellationTarget, setCancellationTarget] = useState(null);
  const [notice, setNotice] = useState("");

  const filteredRequests = useMemo(() => {
    const normalizedQuery = query.trim().toLowerCase();

    return requests.filter((request) => {
      const matchesSearch =
        !normalizedQuery ||
        `req-${request.id}`.includes(normalizedQuery) ||
        request.referenceCode.toLowerCase().includes(normalizedQuery) ||
        request.ward.toLowerCase().includes(normalizedQuery);

      const matchesFilter =
        filter === "all" ||
        (filter === "open" && OPEN_STATUSES.has(request.status)) ||
        (filter === "fulfilled" && request.status === "fulfilled") ||
        (filter === "rejected" && request.status === "rejected");

      return matchesSearch && matchesFilter;
    });
  }, [filter, query, requests]);

  const selectedRequest =
    requests.find((request) => request.id === selectedId) ?? null;

  const openCount = requests.filter((request) =>
    OPEN_STATUSES.has(request.status),
  ).length;
  const issuedUnits = requests.reduce(
    (total, request) => total + request.quantityIssued,
    0,
  );
  const fulfilledCount = requests.filter(
    (request) => request.status === "fulfilled",
  ).length;
  const rejectedCount = requests.filter(
    (request) => request.status === "rejected",
  ).length;

  const cannotCancelStatuses = new Set([
    "fulfilled",
    "rejected",
    "cancellation_requested",
    "cancelled",
    "closed_partially_fulfilled",
  ]);

  const canRequestCancellation =
    selectedRequest &&
    !cannotCancelStatuses.has(selectedRequest.status) &&
    selectedRequest.quantityIssued === 0;

  function handleConfirmCancellation() {
    if (!cancellationTarget) {
      return;
    }

    const immediateCancellation =
      ["submitted", "under_review"].includes(cancellationTarget.status) &&
      cancellationTarget.quantityReserved === 0;
    const nextStatus = immediateCancellation
      ? "cancelled"
      : "cancellation_requested";
    const eventTime = "2026-12-13T10:00:00+05:30";

    setRequests((currentRequests) =>
      currentRequests.map((request) =>
        request.id === cancellationTarget.id
          ? {
              ...request,
              status: nextStatus,
              history: [
                ...request.history,
                { status: nextStatus, at: eventTime },
              ],
            }
          : request,
      ),
    );
    setNotice(
      immediateCancellation
        ? `REQ-${cancellationTarget.id} was cancelled in this synthetic preview.`
        : `Cancellation was requested for REQ-${cancellationTarget.id}.`,
    );
    setCancellationTarget(null);
  }

  return (
    <main className="my-requests-page">
      <header className="my-requests-page__header">
        <h1>My requests</h1>
        <p>Track your hospital&apos;s requests and current fulfilment counts.</p>
      </header>

      {notice && (
        <p className="my-requests-page__notice" role="status">
          {notice}
        </p>
      )}

      <section className="my-requests-page__stats" aria-label="Request summary">
        <HospitalStatCard
          label="Open requests"
          value={openCount}
          description="Still being processed"
          tone="warning"
        />
        <HospitalStatCard
          label="Fulfilled"
          value={fulfilledCount}
          description="Completed synthetic requests"
          tone="success"
        />
        <HospitalStatCard
          label="Units issued"
          value={issuedUnits}
          description="Issued across these requests"
          tone="info"
        />
        <HospitalStatCard
          label="Rejected"
          value={rejectedCount}
          description="Open a request to see its reason"
          tone="danger"
        />
      </section>

      <section className="my-requests-panel" aria-labelledby="all-requests-title">
        <div className="my-requests-panel__toolbar">
          <div>
            <h2 id="all-requests-title">All requests</h2>
            <p>Synthetic prototype data only</p>
          </div>

          <label className="my-requests-search" htmlFor="request-search">
            <span>Search requests</span>
            <input
              id="request-search"
              type="search"
              value={query}
              onChange={(event) => setQuery(event.target.value)}
              placeholder="Request, reference or ward"
            />
          </label>
        </div>

        <div className="my-requests-filters" aria-label="Filter requests">
          {FILTERS.map((item) => (
            <button
              key={item.value}
              type="button"
              className={filter === item.value ? "is-active" : ""}
              aria-pressed={filter === item.value}
              onClick={() => setFilter(item.value)}
            >
              {item.label}
            </button>
          ))}
        </div>

        <div className="my-requests-table-wrap">
          <table className="my-requests-table">
            <thead>
              <tr>
                <th scope="col">Request</th>
                <th scope="col">Date</th>
                <th scope="col">Group</th>
                <th scope="col">Component</th>
                <th scope="col">Requested</th>
                <th scope="col">Remaining</th>
                <th scope="col">Urgency</th>
                <th scope="col">Status</th>
              </tr>
            </thead>
            <tbody>
              {filteredRequests.map((request) => (
                <tr
                  key={request.id}
                  className={selectedId === request.id ? "is-selected" : ""}
                >
                  <td>
                    <button
                      type="button"
                      className="my-requests-table__request"
                      onClick={() => setSelectedId(request.id)}
                      aria-label={`View request REQ-${request.id}`}
                    >
                      REQ-{request.id}
                    </button>
                  </td>
                  <td>{formatDate(request.submittedAt)}</td>
                  <td>{request.bloodGroup}</td>
                  <td>{request.componentLabel}</td>
                  <td>{request.quantityRequested}</td>
                  <td>{request.quantityRemaining}</td>
                  <td>
                    <span
                      className={`my-requests-urgency my-requests-urgency--${request.urgency}`}
                    >
                      {request.urgency === "high" ? "High" : "Standard"}
                    </span>
                  </td>
                  <td>
                    <RequestStatusBadge status={request.status} />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>

          {filteredRequests.length === 0 && (
            <p className="my-requests-empty">No requests match your search.</p>
          )}
        </div>
      </section>

      <section
        className="request-detail-panel"
        aria-labelledby="request-detail-title"
        aria-live="polite"
      >
        {selectedRequest ? (
          <>
            <div className="request-detail-panel__header">
              <div>
                <p>REQ-{selectedRequest.id}</p>
                <h2 id="request-detail-title">Request details and progress</h2>
              </div>
              <RequestStatusBadge status={selectedRequest.status} />
            </div>

            <dl className="request-detail-grid">
              <div><dt>Blood</dt><dd>{selectedRequest.bloodGroup} · {selectedRequest.componentLabel}</dd></div>
              <div><dt>Urgency</dt><dd>{selectedRequest.urgency === "high" ? "High" : "Standard"}</dd></div>
              <div><dt>Requested</dt><dd>{selectedRequest.quantityRequested} units</dd></div>
              <div><dt>Reserved</dt><dd>{selectedRequest.quantityReserved} units</dd></div>
              <div><dt>Issued</dt><dd>{selectedRequest.quantityIssued} units</dd></div>
              <div><dt>Remaining</dt><dd>{selectedRequest.quantityRemaining} units</dd></div>
              <div><dt>Ward</dt><dd>{selectedRequest.ward}</dd></div>
              <div><dt>Reference</dt><dd>{selectedRequest.referenceCode}</dd></div>
              <div><dt>Needed by</dt><dd>{formatDate(selectedRequest.neededBy)}</dd></div>
            </dl>

            <div className="request-history">
              <h3>Lifecycle history</h3>
              <ol>
                {selectedRequest.history.map((event) => (
                  <li key={`${event.status}-${event.at}`}>
                    <span>{statusLabel(event.status)}</span>
                    <time dateTime={event.at}>{formatDate(event.at)}</time>
                  </li>
                ))}
              </ol>
            </div>

            {selectedRequest.rejectionReason && (
              <p className="request-detail-panel__reason">
                <strong>Rejection reason:</strong>{" "}
                {selectedRequest.rejectionReason}
              </p>
            )}

            {canRequestCancellation && (
              <div className="request-cancellation">
                {cancellationTarget?.id === selectedRequest.id ? (
                  <div
                    className="request-cancellation__confirmation"
                    role="alertdialog"
                    aria-labelledby="cancel-confirmation-title"
                    aria-describedby="cancel-confirmation-description"
                  >
                    <h3 id="cancel-confirmation-title">
                      Confirm cancellation
                    </h3>
                    <p id="cancel-confirmation-description">
                      {selectedRequest.quantityReserved > 0
                        ? "This request already has reserved units, so staff must review and safely release the allocation."
                        : "This request has no reserved or issued units and can be cancelled immediately."}
                    </p>
                    <div className="request-cancellation__actions">
                      <button
                        type="button"
                        className="request-cancellation__secondary"
                        onClick={() => setCancellationTarget(null)}
                      >
                        Keep request
                      </button>
                      <button
                        type="button"
                        className="request-cancellation__danger"
                        onClick={handleConfirmCancellation}
                      >
                        {selectedRequest.quantityReserved > 0
                          ? "Request cancellation"
                          : "Cancel request"}
                      </button>
                    </div>
                  </div>
                ) : (
                  <button
                    type="button"
                    className="request-cancellation__danger"
                    onClick={() => {
                      setNotice("");
                      setCancellationTarget(selectedRequest);
                    }}
                  >
                    {selectedRequest.quantityReserved > 0
                      ? "Request cancellation"
                      : "Cancel request"}
                  </button>
                )}
              </div>
            )}

            <p className="request-detail-panel__notice">
              Status and counts describe workflow progress only. They do not
              reserve blood or provide a clinical compatibility decision.
            </p>
          </>
        ) : (
          <p>Select a request to view its details.</p>
        )}
      </section>
    </main>
  );
}
