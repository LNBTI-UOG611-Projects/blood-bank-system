import { useState } from "react";
import Pagination from "../../components/Pagination";
import ReasonModal from "../../components/ReasonModal";
import { BloodGroupChip, Card, EmptyState, SkeletonRows, StatusBadge } from "../../components/ui";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { apiError } from "../../services/admin.service";
import { cancelCampaign, deliverCampaign, listCampaigns } from "../../services/medicalOfficer.service";
import { PAGE_SIZE } from "../../utils/schema";
import { campDate } from "./format";
import CampaignDetailModal from "./CampaignDetailModal";

/**
 * "Past call-ups" under the compose screen: every call-up of this bank, newest first (FR-38).
 * A draft (made but not sent, e.g. the send failed) can be sent or cancelled from here.
 */
export default function PastCallUps({ reloadKey, onChanged }) {
  const toast = useToast();
  const [page, setPage] = useState(1);
  const [reload, setReload] = useState(0);
  const [openId, setOpenId] = useState(null);
  const [cancelling, setCancelling] = useState(null);
  const [sendingId, setSendingId] = useState(null);
  const result = useLoader(() => listCampaigns({ page, perPage: PAGE_SIZE }), JSON.stringify({ page, reload, reloadKey }));
  const data = result.data;

  const changed = () => {
    setReload((n) => n + 1);
    onChanged?.();
  };

  const sendDraft = async (c) => {
    setSendingId(c.id);
    try {
      const { result: r } = await deliverCampaign(c.id);
      toast.success(`${c.label} sent`, `${r.delivered || 0} delivered (simulated) · ${r.failed || 0} failed · ${r.suppressed || 0} suppressed`);
      changed();
    } catch (err) {
      toast.error("Could not send", apiError(err).message);
    } finally {
      setSendingId(null);
    }
  };

  const cancel = async (reason) => {
    try {
      await cancelCampaign(cancelling.id, reason);
      toast.success("Call-up cancelled", `${cancelling.label} will not be sent.`);
      setCancelling(null);
      changed();
      return true;
    } catch (err) {
      toast.error("Could not cancel", apiError(err).message);
      return false;
    }
  };

  return (
    <Card title="Past call-ups" className="past-callups">
      {result.error && <p className="alert alert--error" role="alert">{apiError(result.error).message}</p>}
      <div className={`table-wrap${result.loading ? " is-loading" : ""}`} aria-busy={result.loading}>
        <table className="data-table">
          <thead>
            <tr>
              <th scope="col">Campaign</th>
              <th scope="col">Group</th>
              <th scope="col">Status</th>
              <th scope="col" className="num">Recipients</th>
              <th scope="col" className="num">Delivered*</th>
              <th scope="col" className="num">Failed</th>
              <th scope="col" className="num">Suppressed</th>
              <th scope="col" className="num">Will donate</th>
              <th scope="col"><span className="visually-hidden">Actions</span></th>
            </tr>
          </thead>
          <tbody>
            {result.loading && !data && <SkeletonRows rows={3} cols={9} />}
            {data?.campaigns.map((c) => (
              <tr key={c.id}>
                <td>
                  <button type="button" className="link-button" onClick={() => setOpenId(c.id)}>{c.label}</button>
                  <span className="muted">{campDate(c.createdAt, true)}{c.district ? ` · ${c.district}` : ""}</span>
                </td>
                <td><BloodGroupChip group={c.bloodGroup} /></td>
                <td><StatusBadge kind="campaign" value={c.status} /></td>
                <td className="num">{c.targetCount}</td>
                <td className="num">{c.counts.delivered + c.counts.replied}</td>
                <td className="num">{c.counts.failed}</td>
                <td className="num">{c.counts.suppressed}</td>
                <td className="num">{c.counts.accepted}</td>
                <td className="row-actions">
                  {c.status === "draft" ? (
                    <>
                      <button type="button" className="btn btn--primary btn--sm" disabled={sendingId === c.id}
                        onClick={() => sendDraft(c)}>Send</button>
                      <button type="button" className="btn btn--ghost btn--sm" onClick={() => setCancelling(c)}>Cancel</button>
                    </>
                  ) : (
                    <button type="button" className="btn btn--ghost btn--sm" onClick={() => setOpenId(c.id)}>View</button>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {data && !data.campaigns.length && (
          <EmptyState icon="mail" title="No call-ups yet" text="Select donors above and send your first simulated call-up." />
        )}
      </div>
      {data?.meta && (
        <Pagination page={data.meta.page} pages={data.meta.pages} total={data.meta.total} noun="call-ups" onChange={setPage} />
      )}
      <p className="edit-note">* Simulated delivery. No real SMS is sent by this prototype.</p>

      {openId && <CampaignDetailModal campaignId={openId} onClose={() => setOpenId(null)} onChanged={changed} />}
      {cancelling && (
        <ReasonModal title={`Cancel ${cancelling.label}?`} confirmLabel="Cancel call-up"
          description="The draft will not be sent. The reason is saved in the audit log."
          onConfirm={cancel} onClose={() => setCancelling(null)} />
      )}
    </Card>
  );
}
