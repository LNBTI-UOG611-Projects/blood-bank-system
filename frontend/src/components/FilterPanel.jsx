import { useId, useState } from "react";
import Icon from "./Icon";
import "./FilterPanel.css";

/**
 * A filter area that stays small until you need it (all roles, phone and desktop).
 *
 *   <FilterPanel search={<FormField label="Search" … />} active={2} onClear={reset}>
 *     <FormField label="Role" as="select" … />
 *     <FormField label="Status" as="select" … />
 *   </FilterPanel>
 *
 * - `search` (optional) is always visible: the one field people use most.
 * - The children are the extra filters, hidden behind the "Filters" button.
 * - `active` = how many extra filters are set. It shows on the button, and the panel starts open
 *   when a filter is already set (for example from a dashboard link), so nothing is hidden by surprise.
 * - `onClear` shows a "Clear" button while anything is set.
 */
export default function FilterPanel({ search, active = 0, onClear, children, label = "Filters" }) {
  const [open, setOpen] = useState(() => active > 0);
  const bodyId = useId();

  return (
    <section className={`filter-panel${open ? " is-open" : ""}`} aria-label={label}>
      <div className="filter-panel__bar">
        {search && <div className="filter-panel__search">{search}</div>}
        <div className="filter-panel__actions">
          <button type="button" className="btn btn--ghost filter-panel__toggle" aria-expanded={open} aria-controls={bodyId}
            onClick={() => setOpen((o) => !o)}>
            {label}
            {active > 0 && <span className="filter-panel__count" aria-label={`${active} set`}>{active}</span>}
            <Icon name="chevron-down" className="filter-panel__chevron" />
          </button>
          {onClear && active > 0 && (
            <button type="button" className="btn btn--ghost filter-panel__clear" onClick={onClear}>Clear</button>
          )}
        </div>
      </div>
      <div id={bodyId} className="filter-panel__body" hidden={!open}>
        {children}
      </div>
    </section>
  );
}
