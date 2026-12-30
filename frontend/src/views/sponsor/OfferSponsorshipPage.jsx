import { useEffect, useState } from "react";
import { useNavigate, useSearchParams } from "react-router-dom";
import {
  createSponsorOffer,
  getSponsorOffer,
  listPublishedCamps,
  updateSponsorOffer,
} from "../../services/sponsor.service.js";
import useToast from "../../controllers/useToast";
import errorText from "../../utils/errorText";
import "./sponsor.css";

const EMPTY_FORM = {
  camp_id: "",
  support_type: "refreshments",
  description: "",
  quantity_detail: "",
  delivery_date: "",
};

export default function OfferSponsorshipPage() {
  const navigate = useNavigate();
  const [searchParams] = useSearchParams();
  const editId = searchParams.get("edit");
  const selectedCamp = searchParams.get("camp");
  const [camps, setCamps] = useState([]);
  const [form, setForm] = useState({ ...EMPTY_FORM, camp_id: selectedCamp || "" });
  const [loading, setLoading] = useState(true);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState("");
  const toast = useToast();

  useEffect(() => {
    const requests = [listPublishedCamps({ include_past: editId ? "true" : undefined })];
    if (editId) requests.push(getSponsorOffer(editId));
    Promise.all(requests)
      .then(([campRows, offer]) => {
        setCamps(campRows);
        if (offer) {
          setForm({
            camp_id: String(offer.camp.id),
            support_type: offer.support_type,
            description: offer.description,
            quantity_detail: offer.quantity_detail || "",
            delivery_date: offer.delivery_date || "",
          });
        }
      })
      .catch(() => setError("The sponsorship form could not be loaded."))
      .finally(() => setLoading(false));
  }, [editId]);

  function change(event) {
    setForm((current) => ({ ...current, [event.target.name]: event.target.value }));
  }

  async function submit(event) {
    event.preventDefault();
    setSubmitting(true);
    try {
      if (editId) await updateSponsorOffer(editId, form);
      else await createSponsorOffer(form);
      toast.success(editId ? "Offer updated" : "Offer sent", editId ? "Your changes were saved." : "The camp manager will review it.");
      navigate("/dashboard/sponsor/my-sponsorships", { replace: true });
    } catch (requestError) {
      toast.error("Could not save the offer", errorText(requestError, "Please try again."));
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <div className="sponsor-page">
      <header className="sponsor-page__header"><div>{editId && <h2>Edit proposed offer</h2>}<p>Support a published donation camp with non-monetary help.</p></div></header>
      {error && <div className="sponsor-alert sponsor-alert--error" role="alert">{error}</div>}
      {loading ? <p>Loading sponsorship form…</p> : (
        <section className="sponsor-panel sponsor-form-panel">
          <div className="sponsor-form-intro">
            <h2>Offer support for a camp</h2>
            <p>Your proposed offer goes to the camp manager for review. No payment or financial value is recorded.</p>
          </div>
          <form className="sponsor-form" onSubmit={submit}>
            <label className="sponsor-field sponsor-field--full">Published camp
              <select name="camp_id" value={form.camp_id} onChange={change} required>
                <option value="">Select a published camp</option>
                {camps.map((camp) => <option key={camp.id} value={camp.id}>{camp.name} · {camp.venue} · {new Date(camp.starts_at).toLocaleDateString("en-GB")}</option>)}
              </select>
            </label>
            <label className="sponsor-field">Support type
              <select name="support_type" value={form.support_type} onChange={change} required>
                <option value="publicity">Publicity</option>
                <option value="refreshments">Refreshments</option>
                <option value="venue">Venue</option>
                <option value="transport">Transport</option>
                <option value="other">Other non-monetary support</option>
              </select>
            </label>
            <label className="sponsor-field">Delivery date
              <input name="delivery_date" type="date" value={form.delivery_date} onChange={change} />
            </label>
            <label className="sponsor-field sponsor-field--full">Non-monetary quantity or delivery detail
              <input name="quantity_detail" value={form.quantity_detail} onChange={change} placeholder="Example: 150 sealed drink packs" maxLength="255" />
              <small>Describe items, services, or delivery details—never a monetary amount.</small>
            </label>
            <label className="sponsor-field sponsor-field--full">Description
              <textarea name="description" value={form.description} onChange={change} rows="5" required placeholder="Explain the support you can provide." />
            </label>
            <div className="sponsor-form__actions">
              <button className="sponsor-button sponsor-button--secondary" type="button" onClick={() => navigate("/dashboard/sponsor/my-sponsorships")}>Cancel</button>
              <button className="sponsor-button sponsor-button--primary" type="submit" disabled={submitting}>{submitting ? "Saving…" : editId ? "Save proposed offer" : "Submit proposed offer"}</button>
            </div>
          </form>
        </section>
      )}
    </div>
  );
}
