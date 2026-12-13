import { useMemo, useState } from "react";
import BloodStockCard from "../../components/hospitalRequester/BloodStockCard";
import "./BloodStockPage.css";

const COMPONENTS = [
  { value: "red_cells", label: "Red cells" },
  { value: "whole_blood", label: "Whole blood" },
  { value: "plasma", label: "Plasma" },
  { value: "platelets", label: "Platelets" },
];

const STOCK = {
  red_cells: [42, 8, 36, 5, 14, 3, 51, 6],
  whole_blood: [18, 4, 21, 3, 8, 2, 29, 5],
  plasma: [24, 7, 19, 4, 12, 3, 31, 6],
  platelets: [11, 2, 9, 1, 6, 1, 13, 2],
};

const BLOOD_GROUPS = ["A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"];

export default function BloodStockPage() {
  const [componentType, setComponentType] = useState("red_cells");

  const selectedComponent = COMPONENTS.find(
    (component) => component.value === componentType,
  );

  const stockRows = useMemo(
    () =>
      BLOOD_GROUPS.map((bloodGroup, index) => ({
        bloodGroup,
        availableUnits: STOCK[componentType][index],
      })),
    [componentType],
  );

  return (
    <main className="blood-stock-page">
      <header className="blood-stock-page__header">
        <h1>Blood stock</h1>
        <p>View aggregate availability at your hospital&apos;s assigned bank.</p>
      </header>

      <section
        className="blood-stock-controls"
        aria-label="Stock selection and freshness"
      >
        <div>
          <span>Assigned blood bank</span>
          <strong>National Blood Centre, Narahenpita</strong>
        </div>

        <label htmlFor="stock-component">
          <span>Component</span>
          <select
            id="stock-component"
            value={componentType}
            onChange={(event) => setComponentType(event.target.value)}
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
            <time dateTime="2026-12-13T09:30:00+05:30">
              13 Dec 2026, 09:30
            </time>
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

        <div className="blood-stock-page__grid">
          {stockRows.map((stock) => (
            <BloodStockCard
              key={stock.bloodGroup}
              bloodGroup={stock.bloodGroup}
              componentLabel={selectedComponent.label}
              availableUnits={stock.availableUnits}
            />
          ))}
        </div>

        <p className="blood-stock-panel__notice">
          Availability is informational. It does not reserve blood units,
          expose individual unit details, or provide a clinical compatibility
          decision.
        </p>
      </section>
    </main>
  );
}
