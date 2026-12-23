import { useState } from "react";
import { useSearchParams } from "react-router-dom";
import FilterPanel from "../../components/FilterPanel";
import FormField from "../../components/FormField";
import Pagination from "../../components/Pagination";
import { BloodGroupChip, Card, EmptyState, PageHeader, Skeleton, SkeletonRows, StatusBadge } from "../../components/ui";
import useLoader from "../../controllers/useLoader";
import { apiError } from "../../services/admin.service";
import { getOfficerDonor, listOfficerDonors } from "../../services/medicalOfficer.service";
import { BLOOD_GROUPS, DONOR_STATUSES, PAGE_SIZE } from "../../utils/schema";
import DonorEditModal from "./DonorEditModal";
import DonorHistoryModal from "./DonorHistoryModal";
import { campDate } from "./format";
import "./medical-officer.css";

const EMPTY = { q: "", bloodGroup: "", district: "", status: "", page: 1 };
const dateOrDash = (iso) => (iso ? campDate(iso, true) : "—");

/** The right-hand panel: one donor's summary (Figma "Kasuni Silva" card). */
function DonorPanel({ donorId, children }) {
  const { data: donor, error, loading } = useLoader(() => getOfficerDonor(donorId), `donor-${donorId}`);

  if (error) return <p className="alert alert--error" role="alert">{apiError(error).message}</p>;
  if (!donor || (loading && donor.id !== donorId)) {
    return (
      <div aria-busy="true">
        <Skeleton width="60%" />
        <br />
        <Skeleton width="40%" />
        <br />
        <Skeleton width="90%" height="6rem" />
      </div>
    );
  }

  const active = donor.deferrals.filter((f) => f.active);
  const deferrals = !donor.deferrals.length
    ? "None"
    : active.length
      ? `${donor.deferrals.length} (active${active[0].endDate ? ` until ${campDate(active[0].endDate)}` : ""})`
      : `${donor.deferrals.length} (ended)`;

  const facts = [
    ["Donations", donor.donationsCount],
    ["Last donation", dateOrDash(donor.lastDonationAt)],
    ["Next eligible", donor.nextEligibleOn ? campDate(donor.nextEligibleOn, true) : donor.lastDonationAt ? "No active rule set" : "No donations yet"],
    ["Deferrals", deferrals],
  ];

  return (
    <>
      <div className="donor-panel__head">
        <h3>{donor.fullName}</h3>
        <p className="muted">{donor.donorCode} · {donor.bloodGroup ? donor.bloodGroup.replace("-", "−") : "Group not recorded"}</p>
        <StatusBadge kind="donor" value={donor.status} />
      </div>
      <dl className="camp-facts">
        {facts.map(([label, value]) => (
          <div key={label} className="camp-facts__row">
            <dt>{label}</dt>
            <dd>{value}</dd>
          </div>
        ))}
        <div className="camp-facts__row">
          <dt>SMS opt-in</dt>
          <dd>
            <span className={`badge badge--${donor.smsConsent ? "teal" : "gray"}`}>{donor.smsConsent ? "Yes" : "No"}</span>
          </dd>
        </div>
        {(donor.doNotContact || donor.callupSuppressed) && (
          <div className="camp-facts__row">
            <dt>Contact</dt>
            <dd className="donor-panel__flags">
              {donor.doNotContact && <span className="badge badge--red">Do not contact</span>}
              {donor.callupSuppressed && <span className="badge badge--amber">Call-ups paused</span>}
            </dd>
          </div>
        )}
      </dl>
      {donor.nextEligibleOn && (
        <p className="donor-panel__note">
          Next eligible = last donation + {donor.donationIntervalDays} days (synthetic rule set). A planning date, not a medical decision.
        </p>
      )}
      {children?.(donor)}
    </>
  );
}

/** Medical Officer › Donor records (Figma "28 · Medical Officer · Donor records", FR-07). */
export default function DonorRecordsPage() {
  const [params, setParams] = useSearchParams();
  const [historyOf, setHistoryOf] = useState(null);
  const [editing, setEditing] = useState(null);
  const [version, setVersion] = useState(0); // bumped after a save: reloads the list and the panel
  const [filters, setFilters] = useState(EMPTY);
  const result = useLoader(() => listOfficerDonors({ ...filters, perPage: PAGE_SIZE }), JSON.stringify({ ...filters, version }));
  const donors = result.data?.donors || [];
  const pickedId = Number(params.get("donor"));
  const selectedId = donors.some((d) => d.id === pickedId) ? pickedId : donors[0]?.id;
  const filtered = JSON.stringify({ ...filters, page: 1 }) !== JSON.stringify(EMPTY);
  const extraSet = ["bloodGroup", "district", "status"].filter((k) => filters[k]).length;

  const set = (field) => (e) => setFilters((f) => ({ ...f, [field]: e.target.value, page: 1 }));
  const select = (id) => {
    setParams({ donor: String(id) }, { replace: true });
    // One-column layout (phones, tablets): the record panel sits under the long list, so bring it into view
    if (window.matchMedia("(max-width: 1100px)").matches) {
      requestAnimationFrame(() => document.querySelector(".donor-panel")?.scrollIntoView({ behavior: "smooth", block: "start" }));
    }
  };

  return (
    <>
      <PageHeader icon="user" title="Donor records" description="Search and review registered donors." />

      <FilterPanel active={extraSet}
        onClear={() => setFilters((f) => ({ ...EMPTY, q: f.q }))}
        search={<FormField label="Search" name="q" type="search" icon="search" placeholder="Name, ID or phone"
          value={filters.q} onChange={set("q")} />}>
        <FormField label="Blood group" name="bloodGroup" as="select" placeholder="All"
          options={BLOOD_GROUPS.map((g) => ({ value: g, label: g }))} value={filters.bloodGroup} onChange={set("bloodGroup")} />
        <FormField label="District" name="district" as="select" placeholder="All"
          options={(result.data?.districts || []).map((d) => ({ value: d, label: d }))} value={filters.district} onChange={set("district")} />
        <FormField label="Status" name="status" as="select" placeholder="All"
          options={Object.entries(DONOR_STATUSES).map(([value, s]) => ({ value, label: s.label }))} value={filters.status} onChange={set("status")} />
      </FilterPanel>

      {result.error && (
        <p className="alert alert--error" role="alert"><strong>Could not load donors.</strong> {apiError(result.error).message}</p>
      )}

      <div className="officer-row officer-row--donors">
        <Card title="Donors">
          <p className="muted donor-count">
            {result.data ? `${result.data.meta.registered.toLocaleString("en-LK")} registered` : "Loading…"}
            {result.data && filtered ? ` · ${result.data.meta.total} match` : ""}
          </p>
          <div className={`table-wrap${result.loading ? " is-loading" : ""}`} aria-busy={result.loading}>
            <table className="data-table">
              <thead>
                <tr>
                  <th scope="col">Donor ID</th>
                  <th scope="col">Name</th>
                  <th scope="col">Group</th>
                  <th scope="col">District</th>
                  <th scope="col">Last donation</th>
                  <th scope="col">Status</th>
                </tr>
              </thead>
              <tbody>
                {result.loading && !result.data && <SkeletonRows rows={4} cols={6} />}
                {donors.map((d) => {
                  const active = d.id === selectedId;
                  return (
                    <tr key={d.id} className={`row-pick${active ? " is-selected" : ""}`} onClick={() => select(d.id)}>
                      <td style={{ whiteSpace: "nowrap" }}><code>{d.donorCode}</code></td>
                      <td style={{ whiteSpace: "nowrap" }}>
                        {/* The name is a button, so the keyboard (Tab + Enter) can pick a donor too */}
                        <button type="button" className="link-button" aria-pressed={active} onClick={() => select(d.id)}>
                          {d.fullName}
                        </button>
                      </td>
                      <td>{d.bloodGroup ? <BloodGroupChip group={d.bloodGroup} /> : <span className="muted">—</span>}</td>
                      <td>{d.district}</td>
                      <td style={{ whiteSpace: "nowrap" }}>{dateOrDash(d.lastDonationAt)}</td>
                      <td><StatusBadge kind="donor" value={d.status} /></td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
            {result.data && !donors.length && !result.error && (
              <EmptyState icon="user" title={filtered ? "No donors match these filters" : "No donors yet"}
                text={filtered ? "Try another search or filter." : "Donors appear here when they register."}
                action={filtered && <button type="button" className="btn btn--ghost" onClick={() => setFilters(EMPTY)}>Clear filters</button>} />
            )}
          </div>
          {result.data?.meta && (
            <Pagination page={result.data.meta.page} pages={result.data.meta.pages} total={result.data.meta.total} noun="donors"
              onChange={(page) => setFilters((f) => ({ ...f, page }))} />
          )}
        </Card>

        <Card className="donor-panel">
          {selectedId ? (
            <DonorPanel key={`${selectedId}-${version}`} donorId={selectedId}>
              {(donor) => (
                <div className="donor-panel__actions">
                  <button type="button" className="btn btn--ghost btn--block" onClick={() => setHistoryOf(donor)}>View full history</button>
                  <button type="button" className="btn btn--outline btn--block" onClick={() => setEditing(donor)}>Edit record</button>
                </div>
              )}
            </DonorPanel>
          ) : (
            <EmptyState icon="user" title="Pick a donor" text="Choose a donor to see their record." />
          )}
        </Card>
      </div>

      {historyOf && <DonorHistoryModal donor={historyOf} onClose={() => setHistoryOf(null)} />}
      {editing && (
        <DonorEditModal donor={editing} districts={result.data?.districts || []} onClose={() => setEditing(null)}
          onSaved={() => { setEditing(null); setVersion((n) => n + 1); }} />
      )}
    </>
  );
}
