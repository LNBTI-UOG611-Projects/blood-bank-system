import HospitalStatCard from "../../components/hospitalRequester/HospitalStatCard";
import RecentRequestsTable from "../../components/hospitalRequester/RecentRequestsTable";
import BloodStockCard from "../../components/hospitalRequester/BloodStockCard";
import "./HospitalDashboardPage.css";

/*
 * Temporary synthetic data.
 * Later, Rails will return this data through an API request.
 */
const RECENT_REQUESTS = [
  {
    id: 1046,
    bloodGroup: "O-",
    componentLabel: "Red cells",
    quantityRequested: 2,
    status: "submitted",
  },
  {
    id: 1042,
    bloodGroup: "A+",
    componentLabel: "Platelets",
    quantityRequested: 4,
    status: "partially_reserved",
  },
  {
    id: 1038,
    bloodGroup: "B+",
    componentLabel: "Red cells",
    quantityRequested: 1,
    status: "fulfilled",
  },
];

export default function HospitalDashboardPage() {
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

      <section
        className="hospital-dashboard__stats"
        aria-label="Request summary"
      >
        <HospitalStatCard
          label="Open requests"
          value="3"
          description="Requests still being processed"
          tone="warning"
        />

        <HospitalStatCard
          label="Fulfilled this month"
          value="14"
          description="Units issued for hospital requests"
          tone="success"
        />

        <HospitalStatCard
          label="Waiting for stock"
          value="1"
          description="Request awaiting available stock"
          tone="danger"
        />
      </section>

      <section className="hospital-dashboard__section">
        <h2 className="hospital-dashboard__section-title">
          Recent requests
        </h2>

        <RecentRequestsTable requests={RECENT_REQUESTS} />
      </section>

      <section className="hospital-dashboard__section">
        <h2 className="hospital-dashboard__section-title">
          Assigned-bank stock
        </h2>

        <div className="hospital-dashboard__stock-grid">
          <BloodStockCard
            bloodGroup="A+"
            componentLabel="Red cells"
            availableUnits={42}
          />

          <BloodStockCard
            bloodGroup="O-"
            componentLabel="Red cells"
            availableUnits={6}
          />
        </div>
      </section>
    </main>
  );
}
