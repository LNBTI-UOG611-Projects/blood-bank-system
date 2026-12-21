import { useEffect, useState } from "react";
import HospitalStatCard from "../../components/hospitalRequester/HospitalStatCard";
import RecentRequestsTable from "../../components/hospitalRequester/RecentRequestsTable";
import BloodStockCard from "../../components/hospitalRequester/BloodStockCard";
import { listRequests } from "../../services/requests.service";
import { getAssignedBankStock } from "../../services/stock.service";
import "./HospitalDashboardPage.css";

const OPEN_STATUSES = new Set([
  "submitted",
  "under_review",
  "waiting_for_stock",
  "partially_reserved",
  "reserved",
  "partially_issued",
  "cancellation_requested",
]);

export default function HospitalDashboardPage({ onNavigate }) {
  const [requests, setRequests] = useState([]);
  const [stock, setStock] = useState(null);
  const [state, setState] = useState("loading");
  const [error, setError] = useState("");

  useEffect(() => {
    let active = true;

    Promise.all([listRequests(), getAssignedBankStock("red_cells")])
      .then(([requestData, stockData]) => {
        if (!active) return;
        setRequests(requestData);
        setStock(stockData);
        setState("ready");
      })
      .catch(() => {
        if (!active) return;
        setError("Dashboard data could not be loaded. Try refreshing the page.");
        setState("error");
      });

    return () => {
      active = false;
    };
  }, []);

  const openRequests = requests.filter((request) => OPEN_STATUSES.has(request.status));
  const fulfilled = requests.filter((request) => request.status === "fulfilled");
  const waiting = requests.filter((request) => request.status === "waiting_for_stock");
  const stockPreview = stock?.counts.filter(({ bloodGroup }) =>
    ["A+", "O-"].includes(bloodGroup),
  );

  return (
    <main className="hospital-dashboard">
      <header className="hospital-dashboard__header">
        <h1 className="hospital-dashboard__title">
          Hospital Requester Dashboard
        </h1>

        <p className="hospital-dashboard__subtitle">
          Synthetic prototype data for development only
        </p>
      </header>

      <div className="hospital-dashboard__actions" aria-label="Quick actions">
        <button type="button" onClick={() => onNavigate?.("/hospital/newRequest")}>
          New blood request
        </button>
        <button type="button" onClick={() => onNavigate?.("/hospital/requests")}>
          Track my requests
        </button>
        <button type="button" onClick={() => onNavigate?.("/hospital/stock")}>
          Check blood stock
        </button>
      </div>

      {state === "loading" && (
        <p className="hospital-dashboard__state" role="status">
          Loading synthetic request and stock data…
        </p>
      )}
      {state === "error" && (
        <p className="hospital-dashboard__state hospital-dashboard__state--error" role="alert">
          {error}
        </p>
      )}

      {state === "ready" && <><section
        className="hospital-dashboard__stats"
        aria-label="Request summary"
      >
        <HospitalStatCard
          label="Open requests"
          value={openRequests.length}
          description="Requests still being processed"
          tone="warning"
        />

        <HospitalStatCard
          label="Fulfilled"
          value={fulfilled.length}
          description="Completed synthetic requests"
          tone="success"
        />

        <HospitalStatCard
          label="Waiting for stock"
          value={waiting.length}
          description="Request awaiting available stock"
          tone="danger"
        />
      </section>

      <section className="hospital-dashboard__section">
        <h2 className="hospital-dashboard__section-title">
          Recent requests
        </h2>

        <RecentRequestsTable
          requests={requests.slice(0, 3)}
          onOpenRequest={(requestId) => onNavigate?.(`/hospital/requests?request=${requestId}`)}
        />
      </section>

      <section className="hospital-dashboard__section">
        <h2 className="hospital-dashboard__section-title">
          Assigned-bank stock
        </h2>

        <p className="hospital-dashboard__freshness">
          {stock.assignedBank.name} · aggregate red-cell counts · last updated{" "}
          <time dateTime={stock.updatedAt}>
            {new Intl.DateTimeFormat("en-GB", {
              dateStyle: "medium",
              timeStyle: "short",
              timeZone: "Asia/Colombo",
            }).format(new Date(stock.updatedAt))}
          </time>
        </p>

        <div className="hospital-dashboard__stock-grid">
          {stockPreview.map((item) => (
            <BloodStockCard
              key={item.bloodGroup}
              bloodGroup={item.bloodGroup}
              componentLabel="Red cells"
              availableUnits={item.availableUnits}
            />
          ))}
        </div>
      </section>
      </>}
    </main>
  );
}
