import { useEffect, useMemo, useState } from "react";
import { useSearchParams } from "react-router-dom";
import HospitalStatCard from "../../components/hospitalRequester/HospitalStatCard";
import RequestStatusBadge from "../../components/hospitalRequester/RequestStatusBadge";
import {
  cancelRequest,
  listRequests,
} from "../../services/requests.service";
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

const FILTERS = [
  { value: "all", label: "All" },
  { value: "open", label: "Open" },
  { value: "fulfilled", label: "Fulfilled" },
  { value: "rejected", label: "Rejected" },
  { value: "closed", label: "Cancelled / closed" },
];

function formatDate(value) {
  return new Intl.DateTimeFormat("en-GB", {
    day: "2-digit",
    month: "short",
    year: "numeric",
    hour: "2-digit",
    minute: "2-digit",
    timeZone: "Asia/Colombo",
  }).format(new Date(value));
}

function statusLabel(status) {
  return status
    .split("_")
    .map((word) => word.charAt(0).toUpperCase() + word.slice(1))
    .join(" ");
}

export default function MyRequestsPage() {
  const [searchParams] = useSearchParams();
  const [requests, setRequests] = useState([]);
  const [query, setQuery] = useState("");
  const [filter, setFilter] = useState("all");
  const [selectedId, setSelectedId] = useState(null);
  const [cancellationTarget, setCancellationTarget] = useState(null);
  const [cancellationReason, setCancellationReason] = useState("");
  const [cancellationError, setCancellationError] = useState("");
  const [notice, setNotice] = useState("");
  const [state, setState] = useState("loading");
  const [error, setError] = useState("");
  const requestedId = searchParams.get("request");

  useEffect(() => {
    let active = true;

    listRequests()
      .then((data) => {
        if (!active) return;
        setRequests(data);
        setSelectedId(data.some((item) => item.id === requestedId) ? requestedId : data[0]?.id ?? null);
        setState("ready");
      })
      .catch(() => {
        if (!active) return;
        setError("Requests could not be loaded. Try refreshing the page.");
        setState("error");
      });

    return () => {
      active = false;
    };
  }, [requestedId]);

  const filteredRequests = useMemo(() => {
    const normalizedQuery = query.trim().toLowerCase();

    return requests.filter((request) => {
      const matchesSearch =
        !normalizedQuery ||
        `req-${request.id}`.includes(normalizedQuery) ||
        (request.referenceCode ?? "").toLowerCase().includes(normalizedQuery) ||
        (request.ward ?? "").toLowerCase().includes(normalizedQuery);

      const matchesFilter =
        filter === "all" ||
        (filter === "open" && OPEN_STATUSES.has(request.status)) ||
        (filter === "fulfilled" && request.status === "fulfilled") ||
        (filter === "rejected" && request.status === "rejected") ||
        (filter === "closed" && ["cancelled", "closed_partially_fulfilled"].includes(request.status));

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
    !cannotCancelStatuses.has(selectedRequest.status);

  async function handleConfirmCancellation() {
    if (!cancellationTarget) {
      return;
    }

    if (!cancellationReason.trim()) {
      setCancellationError("Enter a reason for the cancellation request.");
      return;
    }

    try {
      const updated = await cancelRequest(cancellationTarget.id, cancellationReason);
      setRequests((currentRequests) =>
        currentRequests.map((request) =>
          request.id === updated.id ? updated : request,
        ),
      );
      setNotice(
        updated.status === "cancelled"
          ? `REQ-${updated.id} was cancelled in this synthetic preview.`
          : `Cancellation was requested for REQ-${updated.id}.`,
      );
      setCancellationTarget(null);
      setCancellationReason("");
      setCancellationError("");
    } catch (requestError) {
      if (requestError.fieldErrors?.cancellationReason) {
        setCancellationError(requestError.fieldErrors.cancellationReason);
      } else {
        setNotice(requestError.message || "The request could not be cancelled.");
      }
    }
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

      {state === "loading" && (
        <p className="my-requests-page__state" role="status">
          Loading synthetic requests…
        </p>
      )}

      {state === "error" && (
        <p className="my-requests-page__state my-requests-page__state--error" role="alert">
          {error}
        </p>
      )}

      {state === "ready" && (
        <>
          <section
            className="my-requests-page__stats"
            aria-label="Request summary"
          >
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
                  <td data-label="Request">
                    <button
                      type="button"
                      className="my-requests-table__request"
                      onClick={() => setSelectedId(request.id)}
                      aria-label={`View request REQ-${request.id}`}
                    >
                      REQ-{request.id}
                    </button>
                  </td>
                  <td data-label="Date">{formatDate(request.submittedAt)}</td>
                  <td data-label="Group">{request.bloodGroup}</td>
                  <td data-label="Component">{request.componentLabel}</td>
                  <td data-label="Requested">{request.quantityRequested}</td>
                  <td data-label="Remaining">{request.quantityRemaining}</td>
                  <td data-label="Urgency">
                    <span
                      className={`my-requests-urgency my-requests-urgency--${request.urgency}`}
                    >
                      {request.urgency === "high" ? "High" : "Standard"}
                    </span>
                  </td>
                  <td data-label="Status">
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

            {selectedRequest.cancellationReason && (
              <p className="request-detail-panel__reason">
                <strong>Cancellation reason:</strong>{" "}
                {selectedRequest.cancellationReason}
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
                      {selectedRequest.quantityReserved > 0 || selectedRequest.quantityIssued > 0
                        ? "This request has allocated or issued units, so staff must review it and close the workflow safely. Already issued units remain recorded."
                        : "This request has no reserved or issued units and can be cancelled immediately."}
                    </p>
                    <label className="request-cancellation__reason" htmlFor="cancellation-reason">
                      <span>Reason *</span>
                      <textarea
                        id="cancellation-reason"
                        rows="3"
                        value={cancellationReason}
                        onChange={(event) => {
                          setCancellationReason(event.target.value);
                          setCancellationError("");
                        }}
                        autoFocus
                        aria-invalid={Boolean(cancellationError)}
                        aria-describedby={cancellationError ? "cancellation-reason-error" : undefined}
                      />
                    </label>
                    {cancellationError && <p id="cancellation-reason-error" className="request-cancellation__error">{cancellationError}</p>}
                    <div className="request-cancellation__actions">
                      <button
                        type="button"
                        className="request-cancellation__secondary"
                        onClick={() => {
                          setCancellationTarget(null);
                          setCancellationReason("");
                          setCancellationError("");
                        }}
                      >
                        Keep request
                      </button>
                      <button
                        type="button"
                        className="request-cancellation__danger"
                        onClick={handleConfirmCancellation}
                      >
                        {selectedRequest.quantityReserved > 0 || selectedRequest.quantityIssued > 0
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
                      setCancellationReason("");
                      setCancellationError("");
                      setCancellationTarget(selectedRequest);
                    }}
                  >
                    {selectedRequest.quantityReserved > 0 || selectedRequest.quantityIssued > 0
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
        </>
      )}
    </main>
  );
}
