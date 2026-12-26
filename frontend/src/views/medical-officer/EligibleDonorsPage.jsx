import { useState } from "react";
import { Link, useSearchParams } from "react-router-dom";
import FilterPanel from "../../components/FilterPanel";
import FormField from "../../components/FormField";
import Pagination from "../../components/Pagination";
import { BloodGroupChip, Card, EmptyState, PageHeader, SkeletonRows } from "../../components/ui";
import useLoader from "../../controllers/useLoader";
import { apiError } from "../../services/admin.service";
import { listCandidates } from "../../services/medicalOfficer.service";
import { BLOOD_GROUPS, CANDIDATE_EXCLUSIONS, PAGE_SIZE } from "../../utils/schema";
import { campDate } from "./format";
import "./medical-officer.css";

// Same filters on the call-up page, where the officer ticks the recipients and writes the SMS
function callUpLink({ bloodGroup, district, lastBefore }) {
  const q = new URLSearchParams({ group: bloodGroup });
  if (district) q.set("district", district);
  if (lastBefore) q.set("last_before", lastBefore);
  return `/dashboard/medical-officer/call-up-campaigns?${q}`;
}

/**
 * Why other donors in the same group and district are not listed (FR-37, AC-18). Reasons can overlap.
 * Kept, but folded: it answers "why is Kasuni not in the list?" (no SMS consent, donated recently,
 * deferred…) without opening each record, and shows opted-out donors were left out on purpose.
 */
function ExcludedSummary({ excluded }) {
  const reasons = Object.entries(CANDIDATE_EXCLUSIONS).filter(([key]) => excluded[key] > 0);
  if (!reasons.length) return null;
  const total = reasons.reduce((sum, [key]) => sum + excluded[key], 0);
  return (
    <details className="excluded">
      <summary className="excluded__title">Why are some donors not listed? <span className="muted">({total})</span></summary>
      <ul className="excluded__list">
        {reasons.map(([key, label]) => (
          <li key={key} className="excluded__item">
            <strong>{excluded[key]}</strong> {label}
          </li>
        ))}
      </ul>
      <p className="excluded__note">Same blood group and district. One donor can have more than one reason.</p>
    </details>
  );
}

/**
 * Medical Officer › Find eligible donors (Figma "29 · Medical Officer · Find eligible donors", FR-36, AC-18).
 * The list shows CANDIDATES to review for a call-up. It is a filter, not an eligibility decision.
 * Opened from the dashboard's "Start call-up" with ?group=O-
 */
export default function EligibleDonorsPage() {
  const [params] = useSearchParams();
  const startGroup = BLOOD_GROUPS.includes(params.get("group")) ? params.get("group") : "";
  const [filters, setFilters] = useState({ bloodGroup: startGroup, district: "", lastBefore: "", page: 1 });
  const result = useLoader(() => listCandidates({ ...filters, perPage: PAGE_SIZE }), JSON.stringify(filters));
  const data = result.data;
  const rows = data?.candidates || [];
  const set = (field) => (e) => setFilters((f) => ({ ...f, [field]: e.target.value, page: 1 }));
  const extraSet = ["district", "lastBefore"].filter((k) => filters[k]).length;
  const noRuleSet = result.error?.response?.status === 422 && /rule set/i.test(apiError(result.error).message);

  return (
    <>
      <PageHeader icon="search" title="Find eligible donors" />

      <Card className="candidate-filters-card">
        <FilterPanel active={extraSet} onClear={() => setFilters((f) => ({ ...f, district: "", lastBefore: "", page: 1 }))}
          search={<FormField label="Blood group" name="bloodGroup" as="select" placeholder="All groups"
            options={BLOOD_GROUPS.map((g) => ({ value: g, label: g }))} value={filters.bloodGroup} onChange={set("bloodGroup")} />}>
          <FormField label="District" name="district" as="select" placeholder="All districts"
            options={(data?.districts || []).map((d) => ({ value: d, label: d }))} value={filters.district} onChange={set("district")} />
          <FormField label="Last donation before" name="lastBefore" type="date" value={filters.lastBefore || data?.cutoff || ""}
            max={data?.cutoff} onChange={set("lastBefore")}
            hint={data ? `Rule: before ${campDate(data.cutoff, true)} (${data.ruleSet.donationIntervalDays}-day interval). You can only choose earlier.` : undefined} />
          <FormField label="SMS opt-in" name="smsOptIn" as="select" value="yes" disabled
            options={[{ value: "yes", label: "Yes (required)" }]} hint="Only donors who agreed to SMS can be called up." />
        </FilterPanel>
      </Card>

      {noRuleSet ? (
        <p className="alert alert--warning" role="alert">
          <strong>No active rule set.</strong> Candidates are not listed until the Admin activates one (fail closed).
        </p>
      ) : result.error ? (
        <p className="alert alert--error" role="alert"><strong>Could not load candidates.</strong> {apiError(result.error).message}</p>
      ) : null}

      {!noRuleSet && (
        <Card title="Results" action={
          filters.bloodGroup && rows.length ? (
            <Link className="btn btn--primary btn--sm" to={callUpLink(filters)}>Start SMS call-up</Link>
          ) : (
            <button type="button" className="btn btn--primary btn--sm" disabled
              title={filters.bloodGroup ? "No candidates to call up" : "Choose a blood group first: one call-up is for one group"}>
              Start SMS call-up
            </button>
          )
        }>
          <p className="muted candidate-count">
            {data ? `${data.meta.total} ${data.meta.total === 1 ? "candidate" : "candidates"} to review` : "Loading…"}
            {data && ` · rule set v${data.ruleSet.version} · not an eligibility decision`}
          </p>
          <div className={`table-wrap${result.loading ? " is-loading" : ""}`} aria-busy={result.loading}>
            <table className="data-table">
              <thead>
                <tr>
                  <th scope="col">Donor</th>
                  <th scope="col">Group</th>
                  <th scope="col">District</th>
                  <th scope="col">Last donation</th>
                  <th scope="col" className="num">Donations</th>
                </tr>
              </thead>
              <tbody>
                {result.loading && !data && <SkeletonRows rows={4} cols={5} />}
                {rows.map((c) => (
                  <tr key={c.id}>
                    <td>{c.fullName}<span className="muted">{c.donorCode}</span></td>
                    <td>{c.bloodGroup ? <BloodGroupChip group={c.bloodGroup} /> : "—"}</td>
                    <td>{c.district}</td>
                    <td style={{ whiteSpace: "nowrap" }}>{c.lastDonationAt ? campDate(c.lastDonationAt, true) : "Never (first time)"}</td>
                    <td className="num">{c.donationsCount}</td>
                  </tr>
                ))}
              </tbody>
            </table>
            {data && !rows.length && (
              <EmptyState icon="search" title="No candidates for these filters"
                text="Try another district, or check the reasons below." />
            )}
          </div>
          {data?.meta && (
            <Pagination page={data.meta.page} pages={data.meta.pages} total={data.meta.total} noun="candidates"
              onChange={(page) => setFilters((f) => ({ ...f, page }))} />
          )}
          {data && <ExcludedSummary excluded={data.excluded} />}
        </Card>
      )}
    </>
  );
}
