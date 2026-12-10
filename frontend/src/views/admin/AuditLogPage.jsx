import { Fragment, useState } from "react";
import FormField from "../../components/FormField";
import Pagination from "../../components/Pagination";
import useLoader from "../../controllers/useLoader";
import { ROLES } from "../../utils/roles";
import { formatDateTime } from "../../utils/format";
import { apiError, listAuditEvents } from "../../services/admin.service";
import "./admin.css";

// What people see instead of the action codes stored in the database
const ACTION_LABELS = {
  "auth.login": "Logged in",
  "auth.login_failed": "Failed login",
  "auth.logout": "Logged out",
  "user.registered": "Registered",
  "user.created": "Account created",
  "user.updated": "Account edited",
  "user.role_changed": "Role or institution changed",
  "user.disabled": "Account disabled",
  "user.enabled": "Account enabled",
  "user.password_reset": "Password reset",
  "institution.created": "Place added",
  "institution.updated": "Place edited",
  "institution.deactivated": "Place switched off",
  "institution.activated": "Place switched on",
  "link.created": "Hospital–bank link added",
  "link.removed": "Hospital–bank link removed",
  "access.denied": "Blocked attempt",
  "audit.viewed": "Audit log opened",
};

// Each choice becomes API filters
const CATEGORIES = [
  { value: "user.", label: "User accounts" },
  { value: "institution.", label: "Banks & hospitals" },
  { value: "link.", label: "Hospital–bank links" },
  { value: "auth.", label: "Logins & logouts" },
  { value: "denied", label: "Blocked attempts" },
  { value: "audit.", label: "Audit log views" },
];

const OUTCOME_BADGE = { success: "badge--green", failure: "badge--amber", denied: "badge--red" };

/** FR-43: Admin › Audit log — read-only. Opening it is itself recorded. */
export default function AuditLogPage() {
  const [filters, setFilters] = useState({ category: "", from: "", to: "", page: 1 });
  const [open, setOpen] = useState(null); // event id whose details are shown

  const apiFilters = {
    actionPrefix: filters.category && filters.category !== "denied" ? filters.category : undefined,
    outcome: filters.category === "denied" ? "denied" : undefined,
    from: filters.from,
    to: filters.to,
    page: filters.page,
  };
  const result = useLoader(() => listAuditEvents(apiFilters), JSON.stringify(filters));
  const events = result.data?.events || [];
  const meta = result.data?.meta;
  const set = (field) => (e) => setFilters((f) => ({ ...f, [field]: e.target.value, page: 1 }));

  return (
    <>
      <section className="admin-head">
        <div>
          <h2>Audit log</h2>
          <p>
            Every important action, newest first. Nobody can edit or delete these records — not even the admin.
            Opening this page is recorded too.
          </p>
        </div>
      </section>

      <div className="toolbar">
        <FormField label="Show" name="category" as="select" options={CATEGORIES} placeholder="All events"
          value={filters.category} onChange={set("category")} />
        <FormField label="From" name="from" type="date" value={filters.from} onChange={set("from")} />
        <FormField label="To" name="to" type="date" value={filters.to} min={filters.from || undefined} onChange={set("to")} />
        {(filters.category || filters.from || filters.to) && (
          <button type="button" className="btn btn--ghost toolbar__button"
            onClick={() => setFilters({ category: "", from: "", to: "", page: 1 })}>
            Clear filters
          </button>
        )}
      </div>

      {result.error && (
        <p className="alert alert--error" role="alert">
          <strong>Could not load the audit log.</strong> {apiError(result.error).message}
        </p>
      )}

      <div className={`table-wrap${result.loading ? " is-loading" : ""}`} aria-busy={result.loading}>
        <table className="data-table">
          <thead>
            <tr>
              <th scope="col">When</th>
              <th scope="col">Who</th>
              <th scope="col">What</th>
              <th scope="col">Record</th>
              <th scope="col">Result</th>
              <th scope="col">Reason</th>
            </tr>
          </thead>
          <tbody>
            {events.map((ev) => {
              const hasDetails = Object.keys(ev.details).length > 0 || ev.ipAddress;
              return (
                <Fragment key={ev.id}>
                  <tr>
                    <td style={{ whiteSpace: "nowrap" }}>{formatDateTime(ev.createdAt)}</td>
                    <td>
                      {ev.actor ? (
                        <>
                          {ev.actor.email}
                          <span className="muted">{ROLES[ev.actor.role]?.label || ev.actor.role}</span>
                        </>
                      ) : (
                        <span className="muted">Not logged in</span>
                      )}
                    </td>
                    <td className="audit-action">
                      {ACTION_LABELS[ev.action] || ev.action}
                      <code>{ev.action}</code>
                      {hasDetails && (
                        <button type="button" className="text-button" aria-expanded={open === ev.id}
                          onClick={() => setOpen(open === ev.id ? null : ev.id)}>
                          {open === ev.id ? "Hide details" : "Details"}
                        </button>
                      )}
                    </td>
                    <td>{ev.entity ? `${ev.entity.type} #${ev.entity.id}` : <span className="muted">—</span>}</td>
                    <td><span className={`badge ${OUTCOME_BADGE[ev.outcome] || "badge--blue"}`}>{ev.outcome}</span></td>
                    <td>{ev.reason || <span className="muted">—</span>}</td>
                  </tr>
                  {open === ev.id && (
                    <tr>
                      <td colSpan={6}>
                        <pre className="audit-details">
                          {JSON.stringify(ev.details, null, 2)}
                          {ev.ipAddress ? `\nIP address: ${ev.ipAddress}` : ""}
                        </pre>
                      </td>
                    </tr>
                  )}
                </Fragment>
              );
            })}
          </tbody>
        </table>
        {!result.loading && !events.length && !result.error && <p className="table-message">No events for these filters.</p>}
        {result.loading && !result.data && <p className="table-message">Loading the audit log…</p>}
      </div>

      {meta && (
        <Pagination page={meta.page} pages={meta.pages} total={meta.total} noun="events"
          onChange={(page) => setFilters((f) => ({ ...f, page }))} />
      )}
    </>
  );
}
