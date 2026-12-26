import { useEffect, useState } from "react";
import { useNavigate } from "react-router-dom";
import BloodStockCard from "../../components/hospitalRequester/BloodStockCard";
import { getRequesterProfile } from "../../services/hospitalProfile.service";
import { getAssignedBankStock } from "../../services/stock.service";
import "./BloodStockPage.css";

const COMPONENTS = [
  { value: "red_cells", label: "Red cells" },
  { value: "whole_blood", label: "Whole blood" },
  { value: "plasma", label: "Plasma" },
  { value: "platelets", label: "Platelets" },
];

export default function BloodStockPage() {
  const navigate = useNavigate();
  const [componentType, setComponentType] = useState("red_cells");
  const [bloodBankId, setBloodBankId] = useState("");
  const [assignedBanks, setAssignedBanks] = useState([]);
  const [stock, setStock] = useState(null);
  const [state, setState] = useState("loading");
  const [error, setError] = useState("");

  const selectedComponent = COMPONENTS.find(
    (component) => component.value === componentType,
  );

  useEffect(() => {
    let active = true;
    getRequesterProfile()
      .then((profile) => {
        if (!active) return;
        setAssignedBanks(profile.assignedBanks);
        setBloodBankId(String(profile.assignedBanks[0]?.id ?? ""));
      })
      .catch(() => {
        if (!active) return;
        setError("Assigned blood banks could not be loaded.");
        setState("error");
      });
    return () => {
      active = false;
    };
  }, []);

  useEffect(() => {
    let active = true;

    if (!bloodBankId) return undefined;

    getAssignedBankStock(componentType, bloodBankId)
      .then((data) => {
        if (!active) return;
        setStock(data);
        setState("ready");
      })
      .catch(() => {
        if (!active) return;
        setError("Assigned-bank stock could not be loaded.");
        setState("error");
      });

    return () => {
      active = false;
    };
  }, [bloodBankId, componentType]);

  return (
    <div className="blood-stock-page">
      <header className="blood-stock-page__header">
        <p>View aggregate availability at your hospital&apos;s assigned bank.</p>
      </header>

      <section
        className="blood-stock-controls"
        aria-label="Stock selection and freshness"
      >
        <label htmlFor="stock-bank">
          <span>Assigned blood bank</span>
          <select id="stock-bank" value={bloodBankId} onChange={(event) => setBloodBankId(event.target.value)}>
            {assignedBanks.map((bank) => <option key={bank.id} value={bank.id}>{bank.name}</option>)}
          </select>
        </label>

        <label htmlFor="stock-component">
          <span>Component</span>
          <select
            id="stock-component"
            value={componentType}
            onChange={(event) => {
              setState("loading");
              setError("");
              setComponentType(event.target.value);
            }}
          >
            {COMPONENTS.map((component) => (
              <option key={component.value} value={component.value}>
                {component.label}
              </option>
            ))}
          </select>
        </label>

        <div>
          <span>Last updated</span>
          <strong>
            {stock ? (
              <time dateTime={stock.updatedAt}>
                {new Intl.DateTimeFormat("en-GB", {
                  dateStyle: "medium",
                  timeStyle: "short",
                  timeZone: "Asia/Colombo",
                }).format(new Date(stock.updatedAt))}
              </time>
            ) : "—"}
          </strong>
        </div>
      </section>

      <section className="blood-stock-panel" aria-labelledby="stock-title">
        <div className="blood-stock-panel__heading">
          <div>
            <h2 id="stock-title">Available units</h2>
            <p>{selectedComponent.label} · aggregate counts only</p>
          </div>
          <span className="blood-stock-panel__synthetic">Synthetic data</span>
        </div>

        <button type="button" className="blood-stock-panel__request" onClick={() => navigate("/dashboard/hospital/new-request")}>
          Request blood
        </button>

        {state === "loading" && (
          <p className="blood-stock-panel__state" role="status">
            Loading aggregate stock…
          </p>
        )}
        {state === "error" && (
          <p className="blood-stock-panel__state blood-stock-panel__state--error" role="alert">
            {error}
          </p>
        )}

        {state === "ready" && <div className="blood-stock-page__grid">
          {stock.counts.map((item) => (
            <BloodStockCard
              key={item.bloodGroup}
              bloodGroup={item.bloodGroup}
              componentLabel={selectedComponent.label}
              availableUnits={item.availableUnits}
            />
          ))}
        </div>}

        <p className="blood-stock-panel__notice">
          Availability is informational. It does not reserve blood units,
          expose individual unit details, or provide a clinical compatibility
          decision.
        </p>
      </section>
    </div>
  );
}
