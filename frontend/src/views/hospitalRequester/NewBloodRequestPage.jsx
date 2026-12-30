import { useEffect, useRef, useState } from "react";
import { useNavigate } from "react-router-dom";
import BloodStockCard from "../../components/hospitalRequester/BloodStockCard";
import { getRequesterProfile } from "../../services/hospitalProfile.service";
import { createRequest } from "../../services/requests.service";
import { getAssignedBankStock } from "../../services/stock.service";
import useToast from "../../controllers/useToast";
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
  bloodBankId: "",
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
  const navigate = useNavigate();
  const [minimumNeededBy] = useState(() =>
    new Date(Date.now() + 60_000).toISOString().slice(0, 16),
  );
  const [form, setForm] = useState(INITIAL_FORM);
  const [errors, setErrors] = useState({});
  const toast = useToast();
  const [stock, setStock] = useState(null);
  const [assignedBanks, setAssignedBanks] = useState([]);
  const [stockError, setStockError] = useState("");
  const [submitting, setSubmitting] = useState(false);
  const submissionKey = useRef(crypto.randomUUID());

  useEffect(() => {
    let active = true;
    getRequesterProfile()
      .then((profile) => {
        if (!active) return;
        setAssignedBanks(profile.assignedBanks);
        setForm((current) => ({
          ...current,
          bloodBankId: current.bloodBankId || String(profile.assignedBanks[0]?.id ?? ""),
        }));
      })
      .catch(() => {
        if (active) setStockError("Assigned blood banks could not be loaded.");
      });
    return () => {
      active = false;
    };
  }, []);

  useEffect(() => {
    let active = true;

    if (!form.bloodBankId) return undefined;

    getAssignedBankStock(form.componentType || "red_cells", form.bloodBankId)
      .then((data) => {
        if (active) setStock(data);
      })
      .catch(() => {
        if (active) setStockError("Assigned-bank stock could not be loaded.");
      });

    return () => {
      active = false;
    };
  }, [form.bloodBankId, form.componentType]);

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
  }

  function validateForm() {
    const nextErrors = {};
    const quantity = Number(form.quantityRequested);

    if (!form.ward.trim()) {
      nextErrors.ward = "Enter a ward or request purpose.";
    }

    if (!form.bloodBankId) {
      nextErrors.bloodBankId = "Select an assigned blood bank.";
    }

    if (!form.neededBy) {
      nextErrors.neededBy = "Choose when the blood is needed.";
    } else if (new Date(form.neededBy) <= new Date()) {
      nextErrors.neededBy = "Needed-by time must be in the future.";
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

    if (Object.keys(nextErrors).length > 0) {
      toast.error("Please check the form", "Some fields need your attention.");
      return;
    }

    setSubmitting(true);

    try {
      const request = await createRequest(form, {
        idempotencyKey: submissionKey.current,
      });
      toast.success("Request submitted", `REQ-${request.id} was sent to the blood bank.`);
      submissionKey.current = crypto.randomUUID();
      navigate("/dashboard/hospital/my-requests");
    } catch (error) {
      if (error.status === 422 && error.fieldErrors) {
        setErrors(error.fieldErrors);
        toast.error("Please check the form", "Some fields need your attention.");
      } else {
        toast.error("Could not submit", "Your entries were kept. Please try again.");
      }
    } finally {
      setSubmitting(false);
    }
  }

  function handleClear() {
    setForm({ ...INITIAL_FORM, bloodBankId: form.bloodBankId });
    setErrors({});
    submissionKey.current = crypto.randomUUID();
  }

  return (
    <div className="new-request-page">
      <header className="new-request-page__header">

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
              <label htmlFor="blood-bank">Assigned blood bank *</label>

              <select
                id="blood-bank"
                name="bloodBankId"
                value={form.bloodBankId}
                onChange={handleChange}
                required
                aria-invalid={Boolean(errors.bloodBankId)}
                aria-describedby={errors.bloodBankId ? "blood-bank-error" : undefined}
              >
                <option value="">Select assigned blood bank</option>
                {assignedBanks.map((bank) => (
                  <option key={bank.id} value={bank.id}>{bank.name}</option>
                ))}
              </select>
              {errors.bloodBankId && <small id="blood-bank-error" className="new-request-form__error">{errors.bloodBankId}</small>}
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
                min={minimumNeededBy}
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
    </div>
  );
}
