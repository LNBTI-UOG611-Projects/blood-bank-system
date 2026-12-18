import { useState } from "react";
import FormField from "../../components/FormField";
import ReasonModal from "../../components/ReasonModal";
import Icon from "../../components/Icon";
import { PageHeader, SkeletonRows } from "../../components/ui";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { BANK_TYPE_LABELS, INSTITUTION_KIND_LABELS } from "../../utils/roles";
import { activateInstitution, apiError, deactivateInstitution, listInstitutions } from "../../services/admin.service";
import InstitutionFormModal from "./InstitutionFormModal";
import LinksModal from "./LinksModal";
import "./admin.css";

const KIND_TABS = [
  { value: "", label: "All" },
  { value: "blood_bank", label: "Blood banks" },
  { value: "hospital", label: "Hospitals" },
];
const STATUS_FILTER = [
  { value: "active", label: "Active" },
  { value: "inactive", label: "Inactive" },
];

/** FR-02 / FR-25: Admin › Banks & hospitals — add, edit, switch off, and link hospitals to banks. */
export default function InstitutionsPage() {
  const toast = useToast();
  const [search, setSearch] = useState("");
  const [filters, setFilters] = useState({ kind: "", status: "", q: "" });
  const [reload, setReload] = useState(0);
  const [modal, setModal] = useState(null); // { type: "form" | "deactivate" | "links", institution }

  const result = useLoader(() => listInstitutions(filters), JSON.stringify({ ...filters, reload }));
  // Every institution (for the link pop-up), loaded once and refreshed after changes
  const all = useLoader(() => listInstitutions(), `all-${reload}`);

  const refresh = () => setReload((n) => n + 1);
  const close = () => setModal(null);
  const list = result.data || [];

  const handleSaved = (inst, editing) => {
    toast.success(editing ? "Changes saved" : "Added", `${inst.name} ${editing ? "was updated" : "was added"}.`);
    close();
    refresh();
  };

  const handleDeactivate = async (reason) => {
    try {
      const inst = await deactivateInstitution(modal.institution.id, reason);
      toast.success("Switched off", `${inst.name} is now inactive.`);
      close();
      refresh();
      return true;
    } catch (err) {
      toast.error("Could not switch off", apiError(err).message);
      return false;
    }
  };

  const handleActivate = async (inst) => {
    try {
      await activateInstitution(inst.id);
      toast.success("Switched on", `${inst.name} is active again.`);
      refresh();
    } catch (err) {
      toast.error("Could not switch on", apiError(err).message);
    }
  };

  return (
    <>
      <PageHeader icon="building" title="Blood banks & hospitals"
        description="Add and edit places, decide which blood banks each hospital may request from, and switch places off."
        actions={
          <button type="button" className="btn btn--primary"
            onClick={() => setModal({ type: "form", defaultKind: filters.kind })}>
            <Icon name="building" /> Add {filters.kind === "hospital" ? "a hospital" : filters.kind === "blood_bank" ? "a blood bank" : "a place"}
          </button>
        } />

      <div className="toolbar">
        <div className="segmented" role="group" aria-label="Show">
          {KIND_TABS.map((tab) => (
            <button key={tab.value} type="button" aria-pressed={filters.kind === tab.value}
              onClick={() => setFilters((f) => ({ ...f, kind: tab.value }))}>
              {tab.label}
            </button>
          ))}
        </div>
        <form className="toolbar__search" role="search"
          onSubmit={(e) => { e.preventDefault(); setFilters((f) => ({ ...f, q: search.trim() })); }}>
          <FormField label="Search" name="q" type="search" icon="search" placeholder="Name or district"
            value={search} onChange={(e) => setSearch(e.target.value)} />
          <button type="submit" className="btn btn--ghost toolbar__button">Search</button>
        </form>
        <FormField label="Status" name="status" as="select" options={STATUS_FILTER} placeholder="All"
          value={filters.status} onChange={(e) => setFilters((f) => ({ ...f, status: e.target.value }))} />
      </div>

      {result.error && !result.data && (
        <p className="alert alert--error" role="alert">
          <strong>Could not load.</strong> {apiError(result.error).message}
        </p>
      )}

      <div className={`table-wrap${result.loading ? " is-loading" : ""}`} aria-busy={result.loading}>
        <table className="data-table">
          <thead>
            <tr>
              <th scope="col">Name</th>
              <th scope="col">Type</th>
              <th scope="col">Phone</th>
              <th scope="col">Active staff</th>
              <th scope="col">Status</th>
              <th scope="col"><span className="visually-hidden">Actions</span></th>
            </tr>
          </thead>
          <tbody>
            {result.loading && !result.data && <SkeletonRows rows={5} cols={6} />}
            {list.map((inst) => (
              <tr key={inst.id}>
                <td>
                  <strong>{inst.name}</strong>
                  <span className="muted">{inst.district || "No district"}</span>
                </td>
                <td>
                  <span className={`badge ${inst.kind === "hospital" ? "badge--blue" : "badge--red"}`}>
                    {INSTITUTION_KIND_LABELS[inst.kind]}
                  </span>
                  {inst.bankType && <span className="muted">{BANK_TYPE_LABELS[inst.bankType]}</span>}
                </td>
                <td>{inst.phone || <span className="muted">—</span>}</td>
                <td>{inst.activeStaff}</td>
                <td>
                  <span className={`badge ${inst.active ? "badge--green" : "badge--amber"}`}>
                    {inst.active ? "Active" : "Inactive"}
                  </span>
                </td>
                <td>
                  <div className="actions">
                    <button type="button" className="btn btn--ghost btn--sm" aria-label={`Edit ${inst.name}`}
                      onClick={() => setModal({ type: "form", institution: inst })}>
                      Edit
                    </button>
                    {inst.active && (
                      <button type="button" className="btn btn--ghost btn--sm" aria-label={`Links of ${inst.name}`}
                        onClick={() => setModal({ type: "links", institution: inst })}>
                        <Icon name="link" /> {inst.kind === "hospital" ? "Blood banks" : "Hospitals"}
                      </button>
                    )}
                    {inst.active ? (
                      <button type="button" className="btn btn--danger btn--sm" aria-label={`Switch off ${inst.name}`}
                        onClick={() => setModal({ type: "deactivate", institution: inst })}>
                        Switch off
                      </button>
                    ) : (
                      <button type="button" className="btn btn--ghost btn--sm" aria-label={`Switch on ${inst.name}`}
                        onClick={() => handleActivate(inst)}>
                        Switch on
                      </button>
                    )}
                  </div>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {!result.loading && !list.length && !result.error && <p className="table-message">Nothing matches these filters.</p>}
        
      </div>

      {modal?.type === "form" && (
        <InstitutionFormModal institution={modal.institution} defaultKind={modal.defaultKind}
          onSaved={handleSaved} onClose={close} />
      )}
      {modal?.type === "deactivate" && (
        <ReasonModal title={`Switch off ${modal.institution.name}?`}
          description="Nobody can be added to it, and it cannot be linked. Only allowed when no active staff belong to it."
          confirmLabel="Switch off" onConfirm={handleDeactivate} onClose={close} />
      )}
      {modal?.type === "links" && (
        <LinksModal institution={modal.institution} institutions={all.data} onClose={close} />
      )}
    </>
  );
}
