import { useState } from "react";
import { useSearchParams } from "react-router-dom";
import FilterPanel from "../../components/FilterPanel";
import FormField from "../../components/FormField";
import Pagination from "../../components/Pagination";
import ReasonModal from "../../components/ReasonModal";
import Modal from "../../components/Modal";
import Icon from "../../components/Icon";
import { PageHeader, SkeletonRows } from "../../components/ui";
import useAuth from "../../controllers/useAuth";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { ROLES } from "../../utils/roles";
import { formatDate } from "../../utils/format";
import {
  apiError, disableUser, enableUser, listInstitutions, listUsers, resetPassword,
} from "../../services/admin.service";
import UserFormModal from "./UserFormModal";
import TempPasswordModal from "./TempPasswordModal";
import { PAGE_SIZE } from "../../utils/schema";
import "./admin.css";

const ROLE_FILTER = Object.entries(ROLES).map(([value, r]) => ({ value, label: r.label }));
const STATUS_FILTER = [
  { value: "active", label: "Active" },
  { value: "disabled", label: "Disabled" },
];

/** FR-02: Admin › Users — search, add, edit, disable/enable, reset password. */
export default function UsersPage() {
  const { user: me } = useAuth();
  const toast = useToast();
  const [searchParams, setSearchParams] = useSearchParams();

  const [search, setSearch] = useState(""); // what is typed
  const [filters, setFilters] = useState({ q: "", role: "", status: "", page: 1 });
  const [reload, setReload] = useState(0);
  // Which pop-up is open: { type: "form" | "disable" | "reset" | "password", user, ... }
  const [modal, setModal] = useState(searchParams.get("new") ? { type: "form" } : null);

  const users = useLoader(() => listUsers({ ...filters, perPage: PAGE_SIZE }), JSON.stringify({ ...filters, reload }));
  const institutions = useLoader(() => listInstitutions(), "institutions");

  const refresh = () => setReload((n) => n + 1);
  const closeModal = () => {
    setModal(null);
    if (searchParams.get("new")) setSearchParams({}, { replace: true });
  };
  const setFilter = (field) => (e) => setFilters((f) => ({ ...f, [field]: e.target.value, page: 1 }));

  // ---------- Actions ----------
  const handleSaved = ({ user, temporaryPassword }) => {
    refresh();
    if (temporaryPassword) {
      toast.success("Account created", `${user.fullName} can now log in.`);
      setModal({ type: "password", user, password: temporaryPassword, title: "Account created" });
    } else {
      toast.success("Changes saved", `${user.fullName}'s account was updated.`);
      closeModal();
    }
  };

  const handleDisable = async (reason) => {
    try {
      const u = await disableUser(modal.user.id, reason);
      toast.success("Account disabled", `${u.fullName} was logged out and can no longer log in.`);
      closeModal();
      refresh();
      return true;
    } catch (err) {
      toast.error("Could not disable", apiError(err).message);
      return false;
    }
  };

  const handleEnable = async (u) => {
    try {
      await enableUser(u.id);
      toast.success("Account enabled", `${u.fullName} can log in again.`);
      refresh();
    } catch (err) {
      toast.error("Could not enable", apiError(err).message);
    }
  };

  const handleReset = async () => {
    try {
      const { user, temporaryPassword } = await resetPassword(modal.user.id);
      toast.success("Password reset", `${user.fullName} was logged out everywhere.`);
      setModal({ type: "password", user, password: temporaryPassword, title: "New temporary password" });
    } catch (err) {
      toast.error("Could not reset the password", apiError(err).message);
    }
  };

  const list = users.data?.users || [];
  const meta = users.data?.meta;

  return (
    <>
      <PageHeader icon="user" title="User accounts"
        description="Create staff accounts, change roles, and switch accounts off. Every change is recorded in the audit log."
        actions={
          <button type="button" className="btn btn--primary" onClick={() => setModal({ type: "form" })}>
            <Icon name="user" /> Add a user
          </button>
        } />

      <FilterPanel active={[filters.role, filters.status].filter(Boolean).length}
        onClear={() => setFilters((f) => ({ ...f, role: "", status: "", page: 1 }))}
        search={
          <form
            className="toolbar__search"
            role="search"
            onSubmit={(e) => {
              e.preventDefault();
              setFilters((f) => ({ ...f, q: search.trim(), page: 1 }));
            }}
          >
            <FormField label="Search" name="q" type="search" icon="search" placeholder="Name or email (press Enter)"
              value={search} onChange={(e) => setSearch(e.target.value)} />
            <button type="submit" className="btn btn--ghost toolbar__button">Search</button>
          </form>
        }>
        <FormField label="Role" name="role" as="select" options={ROLE_FILTER} placeholder="All roles"
          value={filters.role} onChange={setFilter("role")} />
        <FormField label="Status" name="status" as="select" options={STATUS_FILTER} placeholder="All"
          value={filters.status} onChange={setFilter("status")} />
      </FilterPanel>

      {users.error && !users.data && (
        <p className="alert alert--error" role="alert">
          <strong>Could not load users.</strong> {apiError(users.error).message}
        </p>
      )}

      <div className={`table-wrap${users.loading ? " is-loading" : ""}`} aria-busy={users.loading}>
        <table className="data-table">
          <thead>
            <tr>
              <th scope="col">User</th>
              <th scope="col">Role</th>
              <th scope="col">Institution</th>
              <th scope="col">Status</th>
              <th scope="col"><span className="visually-hidden">Actions</span></th>
            </tr>
          </thead>
          <tbody>
            {users.loading && !users.data && <SkeletonRows rows={5} cols={5} />}
            {list.map((u) => {
              const isSelf = u.id === me.id;
              return (
                <tr key={u.id}>
                  <td>
                    <strong>{u.fullName}</strong> {isSelf && <span className="badge badge--blue">You</span>}
                    <span className="muted">{u.email}</span>
                  </td>
                  <td><span className="badge badge--red">{ROLES[u.role]?.label || u.role}</span></td>
                  <td>{u.institution?.name || <span className="muted">—</span>}</td>
                  <td>
                    {u.active ? (
                      <span className="badge badge--green">Active</span>
                    ) : (
                      <>
                        <span className="badge badge--amber">Disabled</span>
                        <span className="muted">since {formatDate(u.disabledAt)}</span>
                      </>
                    )}
                  </td>
                  <td>
                    <div className="actions">
                      <button type="button" className="btn btn--ghost btn--sm"
                        onClick={() => setModal({ type: "form", user: u })} aria-label={`Edit ${u.fullName}`}>
                        Edit
                      </button>
                      {u.active && (
                        <button type="button" className="btn btn--ghost btn--sm"
                          onClick={() => setModal({ type: "reset", user: u })} aria-label={`Reset password for ${u.fullName}`}>
                          Reset password
                        </button>
                      )}
                      {!isSelf && (u.active ? (
                        <button type="button" className="btn btn--danger btn--sm"
                          onClick={() => setModal({ type: "disable", user: u })} aria-label={`Disable ${u.fullName}`}>
                          Disable
                        </button>
                      ) : (
                        <button type="button" className="btn btn--ghost btn--sm"
                          onClick={() => handleEnable(u)} aria-label={`Enable ${u.fullName}`}>
                          Enable
                        </button>
                      ))}
                    </div>
                  </td>
                </tr>
              );
            })}
          </tbody>
        </table>
        {!users.loading && !list.length && !users.error && (
          <p className="table-message">No accounts match these filters.</p>
        )}
        
      </div>

      {meta && (
        <Pagination page={meta.page} pages={meta.pages} total={meta.total} noun="accounts"
          onChange={(page) => setFilters((f) => ({ ...f, page }))} />
      )}

      {/* ---------- Pop-ups ---------- */}
      {modal?.type === "form" && (
        <UserFormModal user={modal.user} isSelf={modal.user?.id === me.id} institutions={institutions.data}
          onSaved={handleSaved} onClose={closeModal} />
      )}
      {modal?.type === "disable" && (
        <ReasonModal title={`Disable ${modal.user.fullName}?`}
          description="They are logged out at once and cannot log in until an admin enables the account again."
          confirmLabel="Disable account" onConfirm={handleDisable} onClose={closeModal} />
      )}
      {modal?.type === "reset" && (
        <Modal title={`Reset password for ${modal.user.fullName}?`}
          description="Their current password stops working and they are logged out everywhere. You will see a new temporary password once."
          onClose={closeModal} size="sm">
          <form className="modal-actions" onSubmit={(e) => { e.preventDefault(); handleReset(); }}>
            <button type="button" className="btn btn--ghost" onClick={closeModal}>Cancel</button>
            <button type="submit" className="btn btn--primary">Reset password</button>
          </form>
        </Modal>
      )}
      {modal?.type === "password" && (
        <TempPasswordModal title={modal.title} user={modal.user} password={modal.password} onClose={closeModal} />
      )}
    </>
  );
}
