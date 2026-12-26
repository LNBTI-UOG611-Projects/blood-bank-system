import { useState } from "react";
import { useSearchParams } from "react-router-dom";
import FormField from "../../components/FormField";
import Pagination from "../../components/Pagination";
import { Card, EmptyState, PageHeader, SkeletonRows, StatusBadge } from "../../components/ui";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { apiError } from "../../services/admin.service";
import { approveCamp, listOfficerCamps, rejectCamp } from "../../services/medicalOfficer.service";
import { formatDateTime } from "../../utils/format";
import { campDate, campDay, campTime } from "./format";
import { PAGE_SIZE } from "../../utils/schema";
import "./medical-officer.css";

// Figma tabs → API views. "Rejected" camps go back to the camp manager as drafts with a reason.
const TABS = [
  { view: "pending", label: "Pending", title: "Pending camps", empty: "No camps are waiting for you", text: "When a camp manager submits a camp, it appears here." },
  { view: "published", label: "Approved", title: "Approved camps", empty: "No approved camps yet", text: "Camps you approve appear here." },
  { view: "returned", label: "Rejected", title: "Rejected camps", empty: "No rejected camps", text: "Camps you send back stay here until the camp manager submits them again." },
];

/** Medical Officer › Approve camps (Figma "11 · Medical Officer · Approve camps", FR-09). */
export default function CampApprovalsPage() {
  const toast = useToast();
  const [params, setParams] = useSearchParams();
  const [filters, setFilters] = useState({ view: "pending", page: 1 });
  const [reload, setReload] = useState(0);
  const [comment, setComment] = useState("");
  const [commentError, setCommentError] = useState("");
  const [saving, setSaving] = useState(null); // "approve" | "reject"
  const result = useLoader(() => listOfficerCamps({ ...filters, perPage: PAGE_SIZE }), JSON.stringify({ ...filters, reload }));

  const camps = result.data?.camps || [];
  const counts = result.data?.counts || {};
  const tab = TABS.find((t) => t.view === filters.view);
  const pickedId = Number(params.get("camp"));
  const selected = camps.find((c) => c.id === pickedId) || camps[0] || null;

  const select = (camp) => {
    setParams(camp ? { camp: String(camp.id) } : {}, { replace: true });
    setComment("");
    setCommentError("");
  };
  const switchTab = (view) => {
    setFilters({ view, page: 1 });
    select(null);
  };

  const decide = async (action) => {
    const note = comment.trim();
    if (action === "reject" && note.length < 5) {
      setCommentError("Write what the camp manager should change (at least 5 characters).");
      return;
    }
    setSaving(action);
    try {
      const camp = action === "approve" ? await approveCamp(selected.id, note || undefined) : await rejectCamp(selected.id, note);
      if (action === "approve") toast.success("Camp approved", `${camp.venue} is now published for donors and sponsors.`);
      else toast.success("Camp rejected", `${camp.venue} went back to the camp manager with your comment.`);
      select(null);
      setReload((n) => n + 1);
    } catch (err) {
      toast.error(action === "approve" ? "Could not approve" : "Could not reject", apiError(err).message);
    } finally {
      setSaving(null);
    }
  };

  const facts = selected && [
    ["Venue", selected.venue],
    ["District", selected.district],
    ["Date", `${campDay(selected.startsAt)} · ${campTime(selected.startsAt, selected.endsAt)}`],
    ["Blood bank", selected.bloodBankName],
    ["Camp manager", selected.managerName],
    ["Organiser", selected.organiserName],
    ["Organiser phone", selected.organiserPhone],
    ["Expected donors", selected.expectedDonors ?? "—"],
    ["Capacity", selected.capacity ?? "—"],
    ["Sponsors", selected.sponsors.length ? selected.sponsors.join(", ") : "None yet"],
  ];

  return (
    <>
      <PageHeader icon="check-circle" title="Approve donation camps" description="Review camps planned by camp managers." />

      <div className="segmented" role="tablist" aria-label="Which camps">
        {TABS.map((t) => (
          <button key={t.view} type="button" role="tab" aria-selected={filters.view === t.view}
            className={`segmented__item${filters.view === t.view ? " is-active" : ""}`} onClick={() => switchTab(t.view)}>
            {t.label}{counts[t.view] !== undefined ? ` (${counts[t.view]})` : ""}
          </button>
        ))}
      </div>

      {result.error && (
        <p className="alert alert--error" role="alert"><strong>Could not load camps.</strong> {apiError(result.error).message}</p>
      )}

      <div className="officer-row officer-row--review">
        <Card title={tab.title}>
          <div className={`table-wrap${result.loading ? " is-loading" : ""}`} aria-busy={result.loading}>
            <table className="data-table">
              <thead>
                <tr>
                  <th scope="col">Venue</th>
                  <th scope="col">Camp manager</th>
                  <th scope="col">Date</th>
                  <th scope="col" className="num">Expected</th>
                  <th scope="col">Action</th>
                </tr>
              </thead>
              <tbody>
                {result.loading && !result.data && <SkeletonRows rows={3} cols={5} />}
                {camps.map((c) => {
                  const active = selected?.id === c.id;
                  return (
                    <tr key={c.id} className={active ? "is-selected" : undefined} aria-selected={active}>
                      <td className="cell-main">{c.venue}<span className="muted">{c.district}</span></td>
                      <td>{c.managerName || "—"}</td>
                      <td style={{ whiteSpace: "nowrap" }}>{campDate(c.startsAt, true)}</td>
                      <td className="num">{c.expectedDonors ?? "—"}</td>
                      <td>
                        <button type="button" className={`btn btn--sm ${active ? "btn--primary" : "btn--outline"}`}
                          onClick={() => select(c)} aria-pressed={active} aria-label={`Review ${c.venue}`}>
                          Review
                        </button>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
            {result.data && !camps.length && !result.error && <EmptyState icon="calendar" title={tab.empty} text={tab.text} />}
          </div>
          {result.data?.meta && (
            <Pagination page={result.data.meta.page} pages={result.data.meta.pages} total={result.data.meta.total} noun="camps"
              onChange={(page) => setFilters((f) => ({ ...f, page }))} />
          )}
        </Card>

        <Card title="Review camp" action={selected && <StatusBadge kind="camp" value={selected.status} />}
          className="camp-review">
          {!selected ? (
            <EmptyState icon="check-circle" title="Pick a camp" text="Choose Review on a camp to see its details." />
          ) : (
            <>
              <h3 className="camp-review__name">{selected.name}</h3>
              <dl className="camp-facts">
                {facts.map(([label, value]) => (
                  <div key={label} className="camp-facts__row">
                    <dt>{label}</dt>
                    <dd>{value || "—"}</dd>
                  </div>
                ))}
              </dl>

              {selected.status === "pending_approval" && (
                <form className="camp-review__form" noValidate onSubmit={(e) => { e.preventDefault(); decide("approve"); }}>
                  <FormField label="Comment to camp manager" as="textarea" name="comment" placeholder="Optional note"
                    hint="Optional when you approve. Needed when you reject." value={comment} error={commentError}
                    onChange={(e) => { setComment(e.target.value); setCommentError(""); }} />
                  <div className="camp-review__actions">
                    <button type="button" className="btn btn--outline" disabled={!!saving} onClick={() => decide("reject")}>
                      {saving === "reject" && <span className="spinner" aria-hidden="true" />} Reject
                    </button>
                    <button type="submit" className="btn btn--success" disabled={!!saving}>
                      {saving === "approve" && <span className="spinner" aria-hidden="true" />} Approve camp
                    </button>
                  </div>
                </form>
              )}
              {selected.status !== "pending_approval" && selected.approvedByName && (
                <p className="alert alert--success">Approved by {selected.approvedByName} on {formatDateTime(selected.approvedAt)}.</p>
              )}
              {selected.status === "draft" && selected.rejectionReason && (
                <p className="alert alert--warning"><strong>Sent back:</strong> {selected.rejectionReason}</p>
              )}
            </>
          )}
        </Card>
      </div>
    </>
  );
}
