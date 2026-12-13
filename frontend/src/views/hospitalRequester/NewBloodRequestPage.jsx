import { useState } from "react";
import BloodStockCard from "../../components/hospitalRequester/BloodStockCard";
import "./NewBloodRequestPage.css";

const BLOOD_GROUPS = [
  "A+",
  "A-",
  "B+",
  "B-",
  "AB+",
  "AB-",
  "O+",
  "O-",
];

const COMPONENTS = [
  { value: "whole_blood", label: "Whole blood" },
  { value: "red_cells", label: "Red cells" },
  { value: "plasma", label: "Plasma" },
  { value: "platelets", label: "Platelets" },
];

const ASSIGNED_STOCK = [
  { bloodGroup: "A+", availableUnits: 42 },
  { bloodGroup: "A-", availableUnits: 8 },
  { bloodGroup: "B+", availableUnits: 36 },
  { bloodGroup: "B-", availableUnits: 5 },
  { bloodGroup: "AB+", availableUnits: 14 },
  { bloodGroup: "AB-", availableUnits: 3 },
  { bloodGroup: "O+", availableUnits: 51 },
  { bloodGroup: "O-", availableUnits: 6 },
];

const INITIAL_FORM = {
  ward: "",
  referenceCode: "",
  neededBy: "",
  bloodGroup: "",
  componentType: "",
  quantityRequested: 1,
  urgency: "standard",
  note: "",
};

export default function NewBloodRequestPage() {
  const [form, setForm] = useState(INITIAL_FORM);
  const [errors, setErrors] = useState({});
  const [notice, setNotice] = useState("");

  function handleChange(event) {
    const { name, value } = event.target;

    setForm((currentForm) => ({
      ...currentForm,
      [name]: value,
    }));

    setErrors((currentErrors) => ({
      ...currentErrors,
      [name]: undefined,
    }));

    setNotice("");
  }

  function validateForm() {
    const nextErrors = {};
    const quantity = Number(form.quantityRequested);

    if (!form.bloodGroup) {
      nextErrors.bloodGroup = "Select a blood group.";
    }

    if (!form.componentType) {
      nextErrors.componentType = "Select a component.";
    }

    if (!Number.isInteger(quantity) || quantity <= 0) {
      nextErrors.quantityRequested =
        "Quantity must be a positive whole number.";
    }

    return nextErrors;
  }

  function handleSubmit(event) {
    event.preventDefault();

    const nextErrors = validateForm();

    setErrors(nextErrors);
    setNotice("");

    if (Object.keys(nextErrors).length > 0) {
      return;
    }

    setNotice(
      "The form is valid. Rails API submission will be connected later.",
    );
  }

  function handleClear() {
    setForm(INITIAL_FORM);
    setErrors({});
    setNotice("");
  }

  return (
    <main className="new-request-page">
      <header className="new-request-page__header">
        <h1>New blood request</h1>

        <p>
          Submit a request to your hospital&apos;s assigned blood bank.
          Synthetic prototype data only.
        </p>
      </header>

      <div className="new-request-page__content">
        <form
          className="new-request-form"
          onSubmit={handleSubmit}
          noValidate
        >
          <div className="new-request-form__grid">
            <div className="new-request-form__field new-request-form__field--half">
              <label htmlFor="blood-bank">Assigned blood bank</label>

              <input
                id="blood-bank"
                value="National Blood Centre, Narahenpita"
                readOnly
              />
            </div>

            <div className="new-request-form__field new-request-form__field--half">
              <label htmlFor="ward">Ward</label>

              <input
                id="ward"
                name="ward"
                value={form.ward}
                onChange={handleChange}
                placeholder="Example: Ward 12"
              />
            </div>

            <div className="new-request-form__field new-request-form__field--half">
              <label htmlFor="reference-code">
                Non-identifying reference code
              </label>

              <input
                id="reference-code"
                name="referenceCode"
                value={form.referenceCode}
                onChange={handleChange}
                placeholder="Optional"
              />

              <small>
                Do not enter a patient name, national ID or medical identifier.
              </small>
            </div>

            <div className="new-request-form__field new-request-form__field--half">
              <label htmlFor="needed-by">Needed by</label>

              <input
                id="needed-by"
                name="neededBy"
                type="datetime-local"
                value={form.neededBy}
                onChange={handleChange}
              />
            </div>

            <div className="new-request-form__field new-request-form__field--third">
              <label htmlFor="blood-group">Blood group *</label>

              <select
                id="blood-group"
                name="bloodGroup"
                value={form.bloodGroup}
                onChange={handleChange}
                aria-invalid={Boolean(errors.bloodGroup)}
                aria-describedby={
                  errors.bloodGroup ? "blood-group-error" : undefined
                }
              >
                <option value="">Select blood group</option>

                {BLOOD_GROUPS.map((bloodGroup) => (
                  <option key={bloodGroup} value={bloodGroup}>
                    {bloodGroup}
                  </option>
                ))}
              </select>

              {errors.bloodGroup && (
                <small
                  id="blood-group-error"
                  className="new-request-form__error"
                >
                  {errors.bloodGroup}
                </small>
              )}
            </div>

            <div className="new-request-form__field new-request-form__field--third">
              <label htmlFor="component-type">Component *</label>

              <select
                id="component-type"
                name="componentType"
                value={form.componentType}
                onChange={handleChange}
                aria-invalid={Boolean(errors.componentType)}
                aria-describedby={
                  errors.componentType
                    ? "component-type-error"
                    : undefined
                }
              >
                <option value="">Select component</option>

                {COMPONENTS.map((component) => (
                  <option key={component.value} value={component.value}>
                    {component.label}
                  </option>
                ))}
              </select>

              {errors.componentType && (
                <small
                  id="component-type-error"
                  className="new-request-form__error"
                >
                  {errors.componentType}
                </small>
              )}
            </div>

            <div className="new-request-form__field new-request-form__field--third">
              <label htmlFor="quantity-requested">
                Quantity (units) *
              </label>

              <input
                id="quantity-requested"
                name="quantityRequested"
                type="number"
                min="1"
                step="1"
                value={form.quantityRequested}
                onChange={handleChange}
                aria-invalid={Boolean(errors.quantityRequested)}
                aria-describedby={
                  errors.quantityRequested
                    ? "quantity-requested-error"
                    : undefined
                }
              />

              {errors.quantityRequested && (
                <small
                  id="quantity-requested-error"
                  className="new-request-form__error"
                >
                  {errors.quantityRequested}
                </small>
              )}
            </div>
          </div>

          <fieldset className="new-request-form__urgency">
            <legend>Urgency *</legend>

            <label>
              <input
                type="radio"
                name="urgency"
                value="standard"
                checked={form.urgency === "standard"}
                onChange={handleChange}
              />
              Standard
            </label>

            <label>
              <input
                type="radio"
                name="urgency"
                value="high"
                checked={form.urgency === "high"}
                onChange={handleChange}
              />
              High
            </label>
          </fieldset>

          <div className="new-request-form__field">
            <label htmlFor="request-note">Non-identifying note</label>

            <textarea
              id="request-note"
              name="note"
              rows="4"
              value={form.note}
              onChange={handleChange}
              placeholder="Optional operational note"
            />

            <small>
              Do not include patient names or other identifying information.
            </small>
          </div>

          {notice && (
            <p className="new-request-form__notice" role="status">
              {notice}
            </p>
          )}

          <div className="new-request-form__actions">
            <button
              type="button"
              className="new-request-form__button new-request-form__button--secondary"
              onClick={handleClear}
            >
              Clear
            </button>

            <button
              type="submit"
              className="new-request-form__button new-request-form__button--primary"
            >
              Validate request
            </button>
          </div>
        </form>

        <aside
          className="new-request-stock"
          aria-labelledby="assigned-stock-title"
        >
          <h2 id="assigned-stock-title">Assigned-bank stock</h2>

          <p className="new-request-stock__bank">
            National Blood Centre, Narahenpita
          </p>

          <p className="new-request-stock__updated">
            Synthetic red-cell availability preview
          </p>

          <div className="new-request-stock__grid">
            {ASSIGNED_STOCK.map((stock) => (
              <BloodStockCard
                key={stock.bloodGroup}
                bloodGroup={stock.bloodGroup}
                componentLabel="Red cells"
                availableUnits={stock.availableUnits}
              />
            ))}
          </div>

          <p className="new-request-stock__notice">
            Availability is informational and does not reserve blood units.
          </p>
        </aside>
      </div>
    </main>
  );
}