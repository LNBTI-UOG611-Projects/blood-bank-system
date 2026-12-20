import { useEffect, useRef, useState } from "react";
import BloodStockCard from "../../components/hospitalRequester/BloodStockCard";
import { createRequest } from "../../services/requests.service";
import { getAssignedBankStock } from "../../services/stock.service";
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

export default function NewBloodRequestPage({ onCreated }) {
  const [form, setForm] = useState(INITIAL_FORM);
  const [errors, setErrors] = useState({});
  const [notice, setNotice] = useState("");
  const [stock, setStock] = useState(null);
  const [stockError, setStockError] = useState("");
  const [submitting, setSubmitting] = useState(false);
  const submissionKey = useRef(crypto.randomUUID());

  useEffect(() => {
    let active = true;

    getAssignedBankStock(form.componentType || "red_cells")
      .then((data) => {
        if (active) setStock(data);
      })
      .catch(() => {
        if (active) setStockError("Assigned-bank stock could not be loaded.");
      });

    return () => {
      active = false;
    };
  }, [form.componentType]);

  function handleChange(event) {
    const { name, value } = event.target;

    if (name === "componentType") {
      setStockError("");
    }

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

    if (!form.ward.trim()) {
      nextErrors.ward = "Enter a ward or request purpose.";
    }

    if (!form.neededBy) {
      nextErrors.neededBy = "Choose when the blood is needed.";
    }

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

  async function handleSubmit(event) {
    event.preventDefault();

    const nextErrors = validateForm();

    setErrors(nextErrors);
    setNotice("");

    if (Object.keys(nextErrors).length > 0) {
      return;
    }

    setSubmitting(true);

    try {
      const request = await createRequest(form, {
        idempotencyKey: submissionKey.current,
      });
      setNotice(`REQ-${request.id} was submitted with status Submitted.`);
      submissionKey.current = crypto.randomUUID();
      onCreated?.(request);
    } catch (error) {
      if (error.status === 422 && error.fieldErrors) {
        setErrors(error.fieldErrors);
      } else {
        setNotice("The request could not be submitted. Your entries were kept.");
      }
    } finally {
      setSubmitting(false);
    }
  }

  function handleClear() {
    setForm(INITIAL_FORM);
    setErrors({});
    setNotice("");
    submissionKey.current = crypto.randomUUID();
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
                required
                aria-invalid={Boolean(errors.ward)}
                aria-describedby={errors.ward ? "ward-error" : undefined}
              />
              {errors.ward && <small id="ward-error" className="new-request-form__error">{errors.ward}</small>}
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
                aria-invalid={Boolean(errors.referenceCode)}
                aria-describedby={errors.referenceCode ? "reference-code-error reference-code-help" : "reference-code-help"}
              />

              <small id="reference-code-help">
                Do not enter a patient name, national ID or medical identifier.
              </small>
              {errors.referenceCode && <small id="reference-code-error" className="new-request-form__error">{errors.referenceCode}</small>}
            </div>

            <div className="new-request-form__field new-request-form__field--half">
              <label htmlFor="needed-by">Needed by</label>

              <input
                id="needed-by"
                name="neededBy"
                type="datetime-local"
                value={form.neededBy}
                onChange={handleChange}
                required
                aria-invalid={Boolean(errors.neededBy)}
                aria-describedby={errors.neededBy ? "needed-by-error" : undefined}
              />
              {errors.neededBy && <small id="needed-by-error" className="new-request-form__error">{errors.neededBy}</small>}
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
              aria-invalid={Boolean(errors.note)}
              aria-describedby={errors.note ? "request-note-error request-note-help" : "request-note-help"}
            />

            <small id="request-note-help">
              Do not include patient names or other identifying information.
            </small>
            {errors.note && <small id="request-note-error" className="new-request-form__error">{errors.note}</small>}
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
              disabled={submitting}
            >
              Clear
            </button>

            <button
              type="submit"
              className="new-request-form__button new-request-form__button--primary"
              disabled={submitting}
            >
              {submitting ? "Submitting…" : "Submit request"}
            </button>
          </div>
        </form>

        <aside
          className="new-request-stock"
          aria-labelledby="assigned-stock-title"
        >
          <h2 id="assigned-stock-title">Assigned-bank stock</h2>

          <p className="new-request-stock__bank">
            {stock?.assignedBank.name ?? "Loading assigned bank…"}
          </p>

          <p className="new-request-stock__updated">
            Synthetic {COMPONENTS.find((item) => item.value === (form.componentType || "red_cells"))?.label.toLowerCase()} availability ·{" "}
            {stock ? <time dateTime={stock.updatedAt}>last updated {new Intl.DateTimeFormat("en-GB", { dateStyle: "medium", timeStyle: "short", timeZone: "Asia/Colombo" }).format(new Date(stock.updatedAt))}</time> : "loading…"}
          </p>

          {stockError && <p className="new-request-stock__error" role="alert">{stockError}</p>}
          <div className="new-request-stock__grid">
            {stock?.counts.map((item) => (
              <BloodStockCard
                key={item.bloodGroup}
                bloodGroup={item.bloodGroup}
                componentLabel={COMPONENTS.find((component) => component.value === stock.componentType)?.label ?? "Red cells"}
                availableUnits={item.availableUnits}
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
