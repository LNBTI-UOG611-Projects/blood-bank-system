import { useState } from "react";
import FormField from "../../components/FormField";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { apiError, listMyCamps, listNotices, sendNotice } from "../../services/camp.service";
import "./camp-manager.css";

const showTime = (value) => (value ? value.replace("T", " ").slice(0, 16) : "");

/** FR-36..FR-39: Camp manager > Camp SMS (simulated gateway, no real SMS is sent). */
export default function CampSmsPage() {
  const toast = useToast();
  const [reload, setReload] = useState(0);
  const [campId, setCampId] = useState("");
  const [message, setMessage] = useState("");
  const [busy, setBusy] = useState(false);

  const camps = useLoader(() => listMyCamps(), "sms-camps");
  const notices = useLoader(() => listNotices(), `notices-${reload}`);
  const options = (camps.data || [])
    .filter((c) => c.status === "published")
    .map((c) => ({ value: String(c.id), label: `${c.name} · ${c.district}` }));
  const list = notices.data || [];

  const handleSend = async (e) => {
    e.preventDefault();
    setBusy(true);
    try {
      const n = await sendNotice(campId, message);
      toast.success("Notice sent (simulated)", `${n.delivered} delivered, ${n.suppressed} skipped (no consent).`);
      setMessage("");
      setReload((x) => x + 1);
    } catch (err) {
      toast.error("Could not send", apiError(err).message);
    } finally {
      setBusy(false);
    }
  };

  return (
    <>
      <section className="camp-head">
        <h2>Camp SMS notice</h2>
        <p>Tell opted-in donors in the camp's district. Gateway: simulated, no real SMS is sent.</p>
      </section>

      <form className="camp-card" onSubmit={handleSend} noValidate>
        <div className="camp-grid">
          <FormField label="Camp *" name="camp" as="select" options={options} placeholder="Choose a published camp"
            value={campId} onChange={(e) => setCampId(e.target.value)} />
          <FormField label="Message * (max 320 characters)" name="message" as="textarea"
            value={message} onChange={(e) => setMessage(e.target.value)} />
        </div>
        <div className="camp-actions">
          <button type="submit" className="btn btn--primary" disabled={busy || !campId || !message.trim()}>
            Send camp notice
          </button>
        </div>
      </form>

      <section className="camp-card">
        <h3>Sent notices</h3>
        {notices.error && !notices.data && <p className="camp-empty">{apiError(notices.error).message}</p>}
        {notices.data && !list.length && <p className="camp-empty">No notices sent yet.</p>}
        {list.length > 0 && (
         <div className="camp-table-wrap">
          <table className="camp-table">
            <thead>
              <tr>
                <th scope="col">Camp</th>
                <th scope="col">Sent</th>
                <th scope="col">Recipients</th>
                <th scope="col">Delivered</th>
                <th scope="col">Skipped</th>
                <th scope="col">Replied</th>
              </tr>
            </thead>
            <tbody>
              {list.map((n) => (
                <tr key={n.id}>
                  <td><strong>{n.campName}</strong><br /><span>{n.district}</span></td>
                  <td>{showTime(n.createdAt)}</td>
                  <td>{n.recipients}</td>
                  <td>{n.delivered}</td>
                  <td>{n.suppressed}</td>
                  <td>{n.replied}</td>
                </tr>
              ))}
            </tbody>
          </table>
         </div>
        )}
      </section>
    </>
  );
}