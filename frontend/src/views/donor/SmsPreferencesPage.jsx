import { useState } from "react";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { apiError, getSmsPreferences, listMessages, respondToMessage, saveSmsPreferences } from "../../services/donor.service";
import "./donor.css";

const showDate = (value) => (value ? value.replace("T", " ").slice(0, 16) : "—");

/** FR-05, FR-37: Donor > SMS preferences (one consent switch, schema-aligned). */
export default function SmsPreferencesPage() {
  const toast = useToast();
  const [reload, setReload] = useState(0);
  const [busy, setBusy] = useState(false);

  const prefs = useLoader(() => getSmsPreferences(), `prefs-${reload}`);
  const data = prefs.data;
  const messages = useLoader(() => listMessages(), `messages-${reload}`);
  const inbox = messages.data || [];

  const handleReply = async (id, response) => {
    try {
      await respondToMessage(id, response);
      toast.success("Reply sent", response === "accepted" ? "Thank you, see you there." : "Thanks for letting us know.");
      setReload((n) => n + 1);
    } catch (err) {
      toast.error("Could not reply", apiError(err).message);
    }
  };

  const handleToggle = async (e) => {
    e.preventDefault();
    setBusy(true);
    try {
      const next = !data.smsConsent;
      await saveSmsPreferences(next);
      toast.success("Preferences saved", next ? "You will receive SMS alerts." : "You will no longer receive SMS alerts.");
      setReload((n) => n + 1);
    } catch (err) {
      toast.error("Could not save", apiError(err).message);
    } finally {
      setBusy(false);
    }
  };

  return (
    <>
      <section className="donor-head">
        <h2>SMS preferences</h2>
        <p>Choose whether you receive camp notices and urgent call-ups.</p>
      </section>

      <section className="donor-card">
        {prefs.loading && !data && <p className="donor-empty">Loading…</p>}
        {prefs.error && !data && (
          <p className="donor-empty">{apiError(prefs.error).message}. Go to Profile first.</p>
        )}
        {data && (
          <form onSubmit={handleToggle}>
            <p>Mobile number: <strong>{data.phone}</strong></p>
            <p>
              SMS alerts:{" "}
              <span className="donor-badge">{data.smsConsent ? "On" : "Off"}</span>
            </p>
            {data.smsConsent ? (
              <p>Consent given: <strong>{showDate(data.consentAt)}</strong> ({data.consentSource.replace("_", " ")})</p>
            ) : (
              <p>Opted out: <strong>{showDate(data.optedOutAt)}</strong></p>
            )}
            <button type="submit" className="btn btn--primary" disabled={busy}>
              {data.smsConsent ? "Turn SMS alerts off" : "Turn SMS alerts on"}
            </button>
          </form>
        )}
      </section>
      <section className="donor-card">
        <h3>My messages</h3>
        {!inbox.length && <p className="donor-empty">No messages yet.</p>}
        {inbox.map((m) => (
          <div key={m.id} style={{ borderTop: "1px solid #eee", padding: "10px 0" }}>
            <strong>{m.campName || "Urgent call-up from the blood bank"}</strong>
            <p>{m.message}</p>
            {m.status === "replied" ? (
              <span className="donor-badge">You replied: {m.response}</span>
            ) : (
              <>
                <button type="button" className="btn btn--primary btn--sm" onClick={() => handleReply(m.id, "accepted")}>
                  I can come
                </button>{" "}
                <button type="button" className="btn btn--ghost btn--sm" onClick={() => handleReply(m.id, "declined")}>
                  Not now
                </button>
              </>
            )}
          </div>
        ))}
      </section>
    </>
  );
}