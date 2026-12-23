import { useState } from "react";
import Icon from "../../components/Icon";
import FormField from "../../components/FormField";
import ReasonModal from "../../components/ReasonModal";
import { Card, EmptyState, PageHeader, Skeleton, StatusBadge } from "../../components/ui";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import {
  activateRuleSet, apiError, createRuleSet, deleteRuleSet, listRuleSets, updateRuleSet,
} from "../../services/admin.service";
import { BLOOD_GROUPS, COMPONENTS, COMPONENT_KEYS } from "../../utils/schema";
import { formatDateTime } from "../../utils/format";
import "./admin.css";

const SINGLE = [
  { key: "expiry_warning_days", label: "Expiry warning", unit: "days", hint: "Warn about available units expiring within this many days." },
  { key: "donation_interval_days", label: "Donation interval", unit: "days", hint: "Used when filtering call-up candidates (FR-36)." },
  { key: "reservation_minutes", label: "Reservation hold", unit: "minutes", hint: "How long a reserved unit is held for a request." },
];

/** Form values are text while typing; the API turns them into whole numbers and checks the limits. */
function toForm(settings) {
  const s = settings || {};
  return {
    expiry_days: Object.fromEntries(COMPONENT_KEYS.map((c) => [c, String(s.expiry_days?.[c] ?? "")])),
    low_stock: Object.fromEntries(BLOOD_GROUPS.map((g) => [g, String(s.low_stock?.[g] ?? "")])),
    ...Object.fromEntries(SINGLE.map(({ key }) => [key, String(s[key] ?? "")])),
  };
}

function checkForm(form, limits) {
  const errors = {};
  const check = (path, value, key) => {
    const { min, max } = limits[key] || { min: 0, max: 100000 };
    if (!/^\d+$/.test(value) || Number(value) < min || Number(value) > max) errors[path] = `Whole number ${min}–${max}`;
  };
  COMPONENT_KEYS.forEach((c) => check(`expiry_days.${c}`, form.expiry_days[c], "expiry_days"));
  BLOOD_GROUPS.forEach((g) => check(`low_stock.${g}`, form.low_stock[g], "low_stock"));
  SINGLE.forEach(({ key }) => check(key, form[key], key));
  return errors;
}

/** One version: editable when it is a draft, read-only otherwise. Remounted (key) when another version is picked. */
function RuleSetEditor({ ruleSet, limits, usage, onSaved, onActivate, onDelete, onCopy }) {
  const toast = useToast();
  const editable = ruleSet.status === "draft";
  const [label, setLabel] = useState(ruleSet.label);
  const [form, setForm] = useState(() => toForm(ruleSet.settings));
  const [errors, setErrors] = useState({});
  const [saving, setSaving] = useState(false);
  const [dirty, setDirty] = useState(false);
  // A read-only (active or retired) version starts folded: open it to see every value. Drafts stay open.
  const [showValues, setShowValues] = useState(editable);

  const setValue = (group, key) => (e) => {
    const value = e.target.value;
    setForm((f) => (group ? { ...f, [group]: { ...f[group], [key]: value } } : { ...f, [key]: value }));
    setErrors((er) => ({ ...er, [group ? `${group}.${key}` : key]: undefined }));
    setDirty(true);
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const found = checkForm(form, limits);
    if (!label.trim()) found.label = "Give the version a name";
    setErrors(found);
    if (Object.keys(found).length) {
      toast.error("Check the values", "Some numbers are missing or out of range.");
      return;
    }
    setSaving(true);
    try {
      const saved = await updateRuleSet(ruleSet.id, { label: label.trim(), settings: form });
      toast.success("Draft saved", `Version ${saved.version} is saved. Activate it when ready.`);
      setDirty(false);
      onSaved(saved);
    } catch (err) {
      toast.error("Could not save", apiError(err).message);
    } finally {
      setSaving(false);
    }
  };

  const field = (group, key, labelText, unit) => {
    const path = group ? `${group}.${key}` : key;
    return (
      <FormField key={path} label={labelText} name={path} type="number" inputMode="numeric" min={limits[group || key]?.min}
        max={limits[group || key]?.max} step="1" value={group ? form[group][key] : form[key]} error={errors[path]}
        hint={unit} disabled={!editable} onChange={setValue(group, key)} />
    );
  };

  return (
    <form className="rule-editor" onSubmit={handleSubmit} noValidate>
      <div className="rule-editor__head">
        <div>
          <h3>
            Version {ruleSet.version} <StatusBadge kind="ruleSet" value={ruleSet.status} />
          </h3>
          <p className="muted">
            Created by {ruleSet.createdByName || "—"} · {formatDateTime(ruleSet.createdAt)}
            {ruleSet.activatedAt && ` · activated ${formatDateTime(ruleSet.activatedAt)} by ${ruleSet.activatedByName}`}
            {` · used by ${usage[ruleSet.id] || 0} blood unit(s)`}
          </p>
        </div>
        {!editable && (
          <button type="button" className="btn btn--ghost" onClick={() => onCopy(ruleSet)}>Make a draft from this version</button>
        )}
      </div>

      {!editable && (
        <button type="button" className="btn btn--ghost rule-values-toggle" aria-expanded={showValues}
          aria-controls={`rule-values-${ruleSet.id}`} onClick={() => setShowValues((v) => !v)}>
          {showValues ? "Hide" : "Show"} the rules of version {ruleSet.version}
          <Icon name="chevron-down" className={`rule-values-toggle__chevron${showValues ? " is-open" : ""}`} />
        </button>
      )}

      <div id={`rule-values-${ruleSet.id}`} className="rule-values" hidden={!showValues}>
      {!editable && (
        <p className="alert alert--info">
          <strong>Read-only.</strong> Active and retired versions never change, so every unit keeps the exact rules that set
          its expiry. To change a value, make a new draft.
        </p>
      )}

      <FormField label="Version name" name="label" value={label} error={errors.label} disabled={!editable}
        onChange={(e) => { setLabel(e.target.value); setDirty(true); setErrors((er) => ({ ...er, label: undefined })); }} />

      <fieldset className="rule-group">
        <legend>Shelf life — a new unit expires after</legend>
        <div className="rule-grid rule-grid--4">
          {COMPONENT_KEYS.map((c) => field("expiry_days", c, COMPONENTS[c], "days"))}
        </div>
      </fieldset>

      <fieldset className="rule-group">
        <legend>Low-stock alert — warn when available units are below</legend>
        <div className="rule-grid rule-grid--8">
          {BLOOD_GROUPS.map((g) => field("low_stock", g, g, "units"))}
        </div>
      </fieldset>

      <fieldset className="rule-group">
        <legend>Other rules</legend>
        <div className="rule-grid rule-grid--3">
          {SINGLE.map(({ key, label: text, unit, hint }) => (
            <div key={key}>
              {field(null, key, text, unit)}
              <p className="rule-hint">{hint}</p>
            </div>
          ))}
        </div>
      </fieldset>
      </div>

      {editable && (
        <div className="rule-editor__actions">
          <button type="button" className="btn btn--ghost btn--danger-text" onClick={() => onDelete(ruleSet)}>Delete draft</button>
          <span className="rule-editor__spacer" />
          <button type="submit" className="btn btn--ghost" disabled={saving || !dirty}>
            {saving && <span className="spinner" aria-hidden="true" />} Save draft
          </button>
          <button type="button" className="btn btn--primary" disabled={dirty}
            title={dirty ? "Save the draft first" : undefined} onClick={() => onActivate(ruleSet)}>
            Activate version {ruleSet.version}
          </button>
        </div>
      )}
    </form>
  );
}

/** FR-45: Admin › Rule settings — versioned synthetic rules (expiry, low stock, intervals). */
export default function RuleSettingsPage() {
  const toast = useToast();
  const [reload, setReload] = useState(0);
  const [selectedId, setSelectedId] = useState(null);
  const [activating, setActivating] = useState(null);
  const { data, error } = useLoader(listRuleSets, `rule-sets-${reload}`);

  const ruleSets = data?.ruleSets || [];
  const active = ruleSets.find((r) => r.status === "active");
  const selected = ruleSets.find((r) => r.id === selectedId) || ruleSets.find((r) => r.status === "draft") || active || ruleSets[0];
  const refresh = (id) => {
    if (id) setSelectedId(id);
    setReload((n) => n + 1);
  };

  const handleNewDraft = async (from) => {
    try {
      const draft = await createRuleSet({ label: `Synthetic rules (copy of v${(from || active)?.version ?? "defaults"})`, fromId: from?.id });
      toast.success("Draft created", `Version ${draft.version} is a copy you can edit.`);
      refresh(draft.id);
    } catch (err) {
      toast.error("Could not create a draft", apiError(err).message);
    }
  };

  const handleActivate = async (reason) => {
    try {
      const done = await activateRuleSet(activating.id, reason);
      toast.success("Version activated", `Version ${done.version} is now used for new units and warnings.`);
      setActivating(null);
      refresh(done.id);
      return true;
    } catch (err) {
      toast.error("Could not activate", apiError(err).message);
      return false;
    }
  };

  const handleDelete = async (ruleSet) => {
    try {
      await deleteRuleSet(ruleSet.id);
      toast.success("Draft deleted", `Version ${ruleSet.version} was removed.`);
      setSelectedId(null);
      refresh();
    } catch (err) {
      toast.error("Could not delete", apiError(err).message);
    }
  };

  return (
    <>
      <PageHeader icon="key" title="Rule settings"
        description="Synthetic values for expiry, low-stock warnings, donation interval and reservation time. They are test values, not clinical advice. Each change is a new version, and every unit keeps the version it used."
        actions={
          <button type="button" className="btn btn--primary" onClick={() => handleNewDraft(null)} disabled={!data}>
            New draft
          </button>
        } />

      {error && <p className="alert alert--error" role="alert"><strong>Could not load rule sets.</strong> {apiError(error).message}</p>}

      {!data && !error && (
        <Card><Skeleton width="40%" /><br /><Skeleton width="80%" height="8rem" /></Card>
      )}

      {data && !active && (
        <p className="alert alert--warning" role="alert">
          <strong>No active rule set.</strong> New units cannot become available and warnings are off until a version is activated (fail closed).
        </p>
      )}

      {data && !ruleSets.length && (
        <EmptyState icon="key" title="No rule sets yet" text="Run rails db:seed to add version 1, or make a new draft." />
      )}

      {data && ruleSets.length > 0 && (
        <div className="rule-layout">
          <nav className="rule-versions" aria-label="Versions">
            {ruleSets.map((r) => (
              <button key={r.id} type="button" aria-current={selected?.id === r.id ? "true" : undefined}
                className={`rule-version${selected?.id === r.id ? " is-selected" : ""}`} onClick={() => setSelectedId(r.id)}>
                <span className="rule-version__top">
                  <strong>v{r.version}</strong> <StatusBadge kind="ruleSet" value={r.status} />
                </span>
                <span className="rule-version__label">{r.label}</span>
                <span className="muted">{data.usage[r.id] || 0} units</span>
              </button>
            ))}
          </nav>

          <Card>
            {selected && (
              <RuleSetEditor key={`${selected.id}-${selected.updatedAt}`} ruleSet={selected} limits={data.limits} usage={data.usage}
                onSaved={(saved) => refresh(saved.id)} onActivate={setActivating} onDelete={handleDelete} onCopy={handleNewDraft} />
            )}
          </Card>
        </div>
      )}

      {activating && (
        <ReasonModal title={`Activate version ${activating.version}?`}
          description={active ? `Version ${active.version} will be retired. Units already registered keep their version; new units and warnings use version ${activating.version}.` : "New units and warnings will use this version."}
          confirmLabel="Activate" onConfirm={handleActivate} onClose={() => setActivating(null)} />
      )}
    </>
  );
}
