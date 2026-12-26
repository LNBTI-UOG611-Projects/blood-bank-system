import { useState } from "react";
import Modal from "../../components/Modal";
import Pagination from "../../components/Pagination";
import { SkeletonRows, StatusBadge } from "../../components/ui";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { apiError } from "../../services/admin.service";
import { getCampaign, recordReply, retryFailedMessages } from "../../services/medicalOfficer.service";
import { SMS_STATUSES } from "../../utils/schema";
import { formatDateTime } from "../../utils/format";

const FILTERS = [["", "All"], ...Object.entries(SMS_STATUSES).map(([key, s]) => [key, s.label.replace(" (simulated)", "")])];

/**
 * One call-up: message counts, the recipients and their simulated status (FR-38).
 * Failed messages can be retried (consent checked again). A delivered message can get the donor's reply.
 */
export default function CampaignDetailModal({ campaignId, onClose, onChanged }) {
  const toast = useToast();
  const [filters, setFilters] = useState({ status: "", page: 1 });
  const [reload, setReload] = useState(0);
  const [busy, setBusy] = useState(null); // "retry" | log id
  const result = useLoader(() => getCampaign(campaignId, filters), JSON.stringify({ ...filters, reload }));
  const data = result.data;
  const c = data?.campaign;

  const changed = () => {
    setReload((n) => n + 1);
    onChanged();
  };

  const retry = async () => {
    setBusy("retry");
    try {
      const { result: r } = await retryFailedMessages(campaignId);
      toast.success("Retry finished", `${r.delivered || 0} delivered (simulated) · ${r.failed || 0} still failed · ${r.suppressed || 0} suppressed`);
      changed();
    } catch (err) {
      toast.error("Could not retry", apiError(err).message);
    } finally {
      setBusy(null);
    }
  };

  const reply = async (log, response) => {
    setBusy(log.id);
    try {
      await recordReply(campaignId, log.id, response);
      changed();
    } catch (err) {
      toast.error("Could not save the reply", apiError(err).message);
    } finally {
      setBusy(null);
    }
  };

  return (
    <Modal title={c ? c.label : "Call-up"} size="lg" onClose={onClose}
      description={c ? `Gateway: ${c.gateway} · rule set v${c.ruleSetVersion} · created by ${c.createdByName}` : undefined}>
      {result.error && <p className="alert alert--error" role="alert">{apiError(result.error).message}</p>}
      {c && (
        <>
          <ul className="campaign-counts" aria-label="Message counts">
            <li><strong>{c.targetCount}</strong> recipients</li>
            <li><strong>{c.counts.delivered + c.counts.replied}</strong> delivered (simulated)</li>
            <li><strong>{c.counts.failed}</strong> failed</li>
            <li><strong>{c.counts.suppressed}</strong> suppressed</li>
            <li><strong>{c.counts.accepted}</strong> will donate</li>
            <li><strong>{c.counts.declined}</strong> can't donate</li>
          </ul>
          <p className="sms-bubble sms-bubble--spaced">{c.message}</p>

          <div className="campaign-toolbar">
            <label className="campaign-toolbar__filter">
              <span className="muted">Show</span>
              <select className="field__control" value={filters.status} aria-label="Filter by message status"
                onChange={(e) => setFilters({ status: e.target.value, page: 1 })}>
                {FILTERS.map(([value, label]) => <option key={value} value={value}>{label}</option>)}
              </select>
            </label>
            {c.counts.failed > 0 && (
              <button type="button" className="btn btn--outline btn--sm" onClick={retry} disabled={busy === "retry"}>
                {busy === "retry" && <span className="spinner" aria-hidden="true" />}
                Retry failed ({c.counts.failed})
              </button>
            )}
          </div>
        </>
      )}

      <div className={`table-wrap${result.loading ? " is-loading" : ""}`} aria-busy={result.loading}>
        <table className="data-table">
          <thead>
            <tr>
              <th scope="col">Donor</th>
              <th scope="col">Phone</th>
              <th scope="col">Status</th>
              <th scope="col">Reply</th>
            </tr>
          </thead>
          <tbody>
            {result.loading && !data && <SkeletonRows rows={4} cols={4} />}
            {data?.recipients.map((r) => (
              <tr key={r.id}>
                <td style={{ whiteSpace: "nowrap" }}>{r.fullName}<span className="muted">{r.donorCode}</span></td>
                <td style={{ whiteSpace: "nowrap" }}>{r.phoneMasked}</td>
                <td>
                  <StatusBadge kind="sms" value={r.status} />
                  <span className="muted attempts">
                    {r.attempts} {r.attempts === 1 ? "attempt" : "attempts"}
                    {r.lastAttemptAt && ` · ${formatDateTime(r.lastAttemptAt)}`}
                  </span>
                </td>
                <td className="reply-cell">
                  {r.response && <StatusBadge kind="response" value={r.response} />}
                  {["delivered", "replied"].includes(r.status) && (
                    <span className="reply-buttons">
                      {r.response !== "accepted" && (
                        <button type="button" className="btn btn--ghost btn--sm" disabled={busy === r.id}
                          onClick={() => reply(r, "accepted")}>Will donate</button>
                      )}
                      {r.response !== "declined" && (
                        <button type="button" className="btn btn--ghost btn--sm" disabled={busy === r.id}
                          onClick={() => reply(r, "declined")}>Can't donate</button>
                      )}
                    </span>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {data && !data.recipients.length && <p className="muted">No messages with this status.</p>}
      </div>
      {data?.meta && data.meta.pages > 1 && (
        <Pagination page={data.meta.page} pages={data.meta.pages} total={data.meta.total} noun="messages"
          onChange={(page) => setFilters((f) => ({ ...f, page }))} />
      )}
      <p className="edit-note">
        Simulated delivery never means a real SMS was sent. The simulated gateway cannot receive texts, so record what
        the donor told you (reply, call or visit).
      </p>
    </Modal>
  );
}
