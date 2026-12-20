import { useState } from "react";
import HospitalDashboardPage from "./views/hospitalRequester/HospitalDashboardPage";
import NewBloodRequestPage from "./views/hospitalRequester/NewBloodRequestPage";
import MyRequestsPage from "./views/hospitalRequester/MyRequestsPage";
import BloodStockPage from "./views/hospitalRequester/BloodStockPage";
import HospitalProfilePage from "./views/hospitalRequester/HospitalProfilePage";

const PAGES = {
  dashboard: {
    label: "Dashboard",
    component: HospitalDashboardPage,
  },
  newRequest: {
    label: "New Request",
    component: NewBloodRequestPage,
  },
  myRequests: {
    label: "My Requests",
    component: MyRequestsPage,
  },
  bloodStock: {
    label: "Blood Stock",
    component: BloodStockPage,
  },
  profile: {
    label: "Profile",
    component: HospitalProfilePage,
  },
};

export default function App() {
  const [currentPage, setCurrentPage] = useState("dashboard");
  const CurrentPage = PAGES[currentPage].component;

  return (
    <>
      <nav
        aria-label="Development preview"
        style={{
          position: "sticky",
          top: 0,
          zIndex: 1000,
          display: "flex",
          flexWrap: "wrap",
          gap: "8px",
          padding: "12px 16px",
          background: "#ffffff",
          borderBottom: "1px solid #e3e6eb",
        }}
      >
        <strong
          style={{
            marginRight: "12px",
            alignSelf: "center",
            color: "#1f2329",
          }}
        >
          Development preview:
        </strong>

        {Object.entries(PAGES).map(([pageId, page]) => (
          <button
            key={pageId}
            type="button"
            onClick={() => setCurrentPage(pageId)}
            style={{
              minHeight: "40px",
              padding: "8px 14px",
              borderRadius: "8px",
              border:
                currentPage === pageId
                  ? "1px solid #b71c1c"
                  : "1px solid #c5cad2",
              color: currentPage === pageId ? "#ffffff" : "#1f2329",
              background:
                currentPage === pageId ? "#b71c1c" : "#ffffff",
              fontWeight: 600,
              cursor: "pointer",
            }}
          >
            {page.label}
          </button>
        ))}
      </nav>

      <CurrentPage
        onNavigate={setCurrentPage}
        onCreated={() => setCurrentPage("myRequests")}
      />
    </>
  );
}
