import { NavLink, useNavigate, useParams } from "react-router-dom";
import useAuth from "../../controllers/useAuth";
import HospitalDashboardPage from "./HospitalDashboardPage";
import NewBloodRequestPage from "./NewBloodRequestPage";
import MyRequestsPage from "./MyRequestsPage";
import BloodStockPage from "./BloodStockPage";
import HospitalProfilePage from "./HospitalProfilePage";

const PAGES = {
  "": { label: "Dashboard", component: HospitalDashboardPage },
  "new-request": { label: "New request", component: NewBloodRequestPage },
  "my-requests": { label: "My requests", component: MyRequestsPage },
  "blood-stock": { label: "Blood stock", component: BloodStockPage },
  profile: { label: "Profile", component: HospitalProfilePage },
};

const SECTION_FOR = {
  dashboard: "",
  newRequest: "new-request",
  myRequests: "my-requests",
  bloodStock: "blood-stock",
  profile: "profile",
  "/hospital/newRequest": "new-request",
  "/hospital/requests": "my-requests",
  "/hospital/stock": "blood-stock",
  "/hospital/profile": "profile",
};

/** Temporary Hospital Requester shell until the shared DashboardLayout reaches main. */
export default function HospitalRequesterArea() {
  const { section = "" } = useParams();
  const navigate = useNavigate();
  const { logout } = useAuth();
  const go = (id) => {
    const [path, query = ""] = String(id).split("?");
    const target = SECTION_FOR[path] ?? "";
    navigate(`/dashboard/hospital${target ? `/${target}` : ""}${query ? `?${query}` : ""}`);
  };
  const Page = (PAGES[section] || PAGES[""]).component;

  return (
    <>
      <nav
        aria-label="Hospital requester"
        style={{
          display: "flex",
          flexWrap: "wrap",
          gap: 8,
          padding: "12px 16px",
          borderBottom: "1px solid #e3e6eb",
          background: "#fff",
        }}
      >
        {Object.entries(PAGES).map(([key, page]) => (
          <NavLink
            key={key || "home"}
            end
            to={`/dashboard/hospital${key ? `/${key}` : ""}`}
            className="btn btn--ghost btn--sm"
          >
            {page.label}
          </NavLink>
        ))}
        <button
          type="button"
          className="btn btn--ghost btn--sm"
          style={{ marginLeft: "auto" }}
          onClick={async () => {
            await logout();
            navigate("/login", { replace: true });
          }}
        >
          Log out
        </button>
      </nav>
      <Page onNavigate={go} onCreated={() => go("myRequests")} onRequest={() => go("newRequest")} />
    </>
  );
}
