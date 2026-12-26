import { useState } from "react";
import { useSearchParams } from "react-router-dom";
import Checkbox from "../../components/Checkbox";
import FormField from "../../components/FormField";
import Modal from "../../components/Modal";
import Pagination from "../../components/Pagination";
import { BloodGroupChip, Card, EmptyState, PageHeader, SkeletonRows } from "../../components/ui";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { apiError } from "../../services/admin.service";
import { createCampaign, deliverCampaign, getOfficerDashboard, listCandidates } from "../../services/medicalOfficer.service";
import { BLOOD_GROUPS } from "../../utils/schema";
import { campDate } from "./format";
import PastCallUps from "./PastCallUps";
import "./medical-officer.css";

const MAX_LENGTH = 320; // two SMS parts (backend SmsCampaign::MAX_LENGTH)
const pretty = (group) => group.replace("-", "−");
const MONTH = new Intl.DateTimeFormat("en-GB", { month: "short", year: "numeric" });

// The starting message. The officer can change it; it must not mention screening or diagnosis (FR-39).
const template = (group, bankName) =>
  `Urgent: ${group} blood is needed at ${bankName || "our blood bank"}. Please visit this week. Reply YES to confirm.`;

/** "Send N simulated SMS?" — the officer's final confirmation of the reviewed recipients (FR-37). */
function ConfirmSend({ count, group, message, sending, onConfirm, onClose }) {
  return (
    <Modal title={`Send ${count} simulated SMS?`} onClose={onClose} size="sm"
      description="Simulated gateway: no real SMS leaves the system.">
      <dl className="camp-facts">
        <div className="camp-facts__row"><dt>Blood group</dt><dd>{pretty(group)}</dd></div>
        <div className="camp-facts__row"><dt>Recipients</dt><dd>{count} selected</dd></div>
      </dl>
      <p className="sms-bubble sms-bubble--spaced">{message}</p>
      <p className="edit-note">
        Consent is checked again for each donor just before sending. Anyone who opted out, was paused or deferred
        since this list was made is suppressed, not sent.
      </p>
      <div className="modal-actions">
        <button type="button" className="btn btn--ghost" onClick={onClose}>Back</button>
        <button type="button" className="btn btn--primary" onClick={onConfirm} disabled={sending}>
          {sending && <span className="spinner" aria-hidden="true" />}
          Send SMS call-up
        </button>
      </div>
    </Modal>
  );
}

/**
 * Medical Officer › Call-up campaigns (Figma "10 · Medical Officer · Call-up campaign", FR-37 / FR-38 / FR-39).
 * Left: candidates to review, with a checkbox each. Right: compose the SMS and send it through the SIMULATED gateway.
 * Opened from "Find eligible donors" with ?group=O-&district=Colombo&last_before=2026-07-10
 */
export default function CallUpCampaignPage() {
  const toast = useToast();
  const [params] = useSearchParams();
  const startGroup = BLOOD_GROUPS.includes(params.get("group")) ? params.get("group") : "";
  const [filters, setFilters] = useState({
    bloodGroup: startGroup, district: params.get("district") || "", lastBefore: params.get("last_before") || "", page: 1,
  });
  const [selected, setSelected] = useState(() => new Set());
  const [message, setMessage] = useState(null); // null = not edited yet, so it follows the blood group
  const [confirming, setConfirming] = useState(false);
  const [sending, setSending] = useState(false);
  const [sent, setSent] = useState(0); // reloads the list after a send

  const dash = useLoader(getOfficerDashboard, "dashboard");
  const lowStock = dash.data?.lowStock || [];
  const group = filters.bloodGroup || lowStock[0]?.blood_group || ""; // nothing chosen → the worst low-stock group
  const bankName = dash.data?.bank?.name;

  const result = useLoader(
    () => (group ? listCandidates({ ...filters, bloodGroup: group }) : Promise.resolve(null)),
    JSON.stringify({ ...filters, group, sent })
  );
  const data = result.data;
  const rows = data?.candidates || [];
  const low = lowStock.find((w) => w.blood_group === group);
  const text = message ?? (group ? template(group, bankName) : "");
  const tooLong = text.length > MAX_LENGTH;

  // A different blood group or district is a different recipient list: start the selection again
  const setFilter = (field) => (e) => {
    setFilters((f) => ({ ...f, [field]: e.target.value, page: 1 }));
    if (field !== "page") setSelected(new Set());
  };
  const toggle = (id) => setSelected((s) => {
    const next = new Set(s);
    if (next.has(id)) next.delete(id); else next.add(id);
    return next;
  });
  const pageIds = rows.map((c) => c.id);
  const allOnPage = pageIds.length > 0 && pageIds.every((id) => selected.has(id));
  const toggleAll = () => setSelected((s) => {
    const next = new Set(s);
    pageIds.forEach((id) => (allOnPage ? next.delete(id) : next.add(id)));
    return next;
  });

  const send = async () => {
    setSending(true);
    try {
      const made = await createCampaign({ bloodGroup: group, district: filters.district, lastBefore: filters.lastBefore,
        donorIds: [...selected], message: text });
      const { result: r } = await deliverCampaign(made.campaign.id);
      const parts = [`${r.delivered || 0} delivered (simulated)`];
      if (r.failed) parts.push(`${r.failed} failed (you can retry)`);
      if (r.suppressed) parts.push(`${r.suppressed} suppressed (consent changed)`);
      if (made.skipped) parts.push(`${made.skipped} skipped (no longer candidates)`);
      toast.success(`${made.campaign.label} sent`, parts.join(" · "));
      setSelected(new Set());
      setMessage(null);
      setConfirming(false);
      setSent((n) => n + 1);
    } catch (err) {
      toast.error("Could not send the call-up", apiError(err).message);
    } finally {
      setSending(false);
    }
  };

  const noRuleSet = result.error?.response?.status === 422 && /rule set/i.test(apiError(result.error).message);
  const canSend = selected.size > 0 && text.trim() && !tooLong && !noRuleSet;

  return (
    <>
      <PageHeader icon="mail" title="SMS call-up campaign" description="Find eligible donors and ask them to come in" />

      {low && (
        <section className="officer-alert" aria-label="Low stock alert">
          <div>
            <h2 className="officer-alert__title">{pretty(group)} stock is below the minimum</h2>
            <p className="officer-alert__text">
              {low.available} {low.available === 1 ? "unit" : "units"} left at {bankName}. The minimum level is {low.threshold} units.
            </p>
          </div>
        </section>
      )}

      {noRuleSet && (
        <p className="alert alert--warning" role="alert">
          <strong>No active rule set.</strong> No candidates and no call-ups until the Admin activates one (fail closed).
        </p>
      )}
      {result.error && !noRuleSet && (
        <p className="alert alert--error" role="alert"><strong>Could not load candidates.</strong> {apiError(result.error).message}</p>
      )}

      <div className="officer-row officer-row--callup">
        <Card title="Candidates to review">
          <p className="muted candidate-count">
            {data ? `${data.meta.total} ${data.meta.total === 1 ? "donor matches" : "donors match"} and opted in to SMS · not an eligibility decision`
              : group ? "Loading…" : "Choose a blood group"}
          </p>
          <div className="callup-filters">
            <FormField label="Blood group" name="bloodGroup" as="select" placeholder="Choose…"
              options={BLOOD_GROUPS.map((g) => ({ value: g, label: g }))} value={group} onChange={setFilter("bloodGroup")} />
            <FormField label="District" name="district" as="select" placeholder="All districts"
              options={(data?.districts || []).map((d) => ({ value: d, label: d }))} value={filters.district} onChange={setFilter("district")} />
            <FormField label="Last donation before" name="lastBefore" type="date" value={filters.lastBefore || data?.cutoff || ""}
              max={data?.cutoff} onChange={setFilter("lastBefore")} />
          </div>

          <div className={`table-wrap${result.loading ? " is-loading" : ""}`} aria-busy={result.loading}>
            <table className="data-table callup-table">
              <thead>
                <tr>
                  <th scope="col" className="callup-table__pick">
                    <Checkbox label={<span className="visually-hidden">Select all on this page</span>} checked={allOnPage}
                      onChange={toggleAll} disabled={!rows.length} />
                  </th>
                  <th scope="col">Donor</th>
                  <th scope="col">Group</th>
                  <th scope="col">District</th>
                  <th scope="col">Last donation</th>
                  <th scope="col">Phone</th>
                </tr>
              </thead>
              <tbody>
                {result.loading && !data && <SkeletonRows rows={4} cols={6} />}
                {rows.map((c) => (
                  <tr key={c.id} className={selected.has(c.id) ? "is-selected" : ""}>
                    <td className="callup-table__pick">
                      <Checkbox label={<span className="visually-hidden">Select {c.fullName}</span>} checked={selected.has(c.id)}
                        onChange={() => toggle(c.id)} />
                    </td>
                    <td>{c.fullName}<span className="muted">{c.donorCode}</span></td>
                    <td><BloodGroupChip group={c.bloodGroup} /></td>
                    <td>{c.district}</td>
                    <td style={{ whiteSpace: "nowrap" }}>{c.lastDonationAt ? campDate(c.lastDonationAt, true) : "Never (first time)"}</td>
                    <td style={{ whiteSpace: "nowrap" }}>{c.phoneMasked}</td>
                  </tr>
                ))}
              </tbody>
            </table>
            {data && !rows.length && (
              <EmptyState icon="search" title="No candidates for these filters" text="Try another district or an earlier date." />
            )}
          </div>
          {data?.meta && data.meta.pages > 1 && (
            <Pagination page={data.meta.page} pages={data.meta.pages} total={data.meta.total} noun="donors"
              onChange={(page) => setFilters((f) => ({ ...f, page }))} />
          )}
        </Card>

        <Card title="Compose SMS" className="compose-card">
          <div className="compose">
            <FormField label="Campaign" name="campaignName" readOnly
              value={group ? `${pretty(group)} call-up · ${MONTH.format(new Date())}` : ""}
              hint="Named from the blood group and month." />
            <FormField label="Message" name="message" as="textarea" rows={4} value={text}
              onChange={(e) => setMessage(e.target.value)} maxLength={MAX_LENGTH + 40}
              error={tooLong ? `Keep it to ${MAX_LENGTH} characters (2 SMS).` : undefined}
              hint={`${text.length}/${MAX_LENGTH} · no screening, diagnosis or patient details`} />
            <div className="sms-preview">
              <p className="sms-preview__title">SMS PREVIEW</p>
              <p className="sms-bubble">{text || "Your message appears here."}</p>
            </div>
            <dl className="camp-facts compose__facts">
              <div className="camp-facts__row"><dt>Recipients</dt><dd>{selected.size} selected</dd></div>
              <div className="camp-facts__row">
                <dt>Gateway</dt><dd><span className="badge badge--gray">Simulated</span></dd>
              </div>
            </dl>
            <button type="button" className="btn btn--primary btn--block" disabled={!canSend} onClick={() => setConfirming(true)}>
              Send SMS call-up
            </button>
          </div>
        </Card>
      </div>

      <PastCallUps reloadKey={sent} />

      {confirming && (
        <ConfirmSend count={selected.size} group={group} message={text} sending={sending}
          onConfirm={send} onClose={() => !sending && setConfirming(false)} />
      )}
    </>
  );
}
