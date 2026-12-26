import { STATUS_SETS } from "../../utils/schema";
import "./ui.css";

/**
 * A coloured label for any status from the shared schema, e.g.
 *   <StatusBadge kind="request" value="waiting_for_stock" />   → amber "Waiting for stock"
 * kind: unit | screening | request | reservation | camp | appointment | sponsorship | sms | ruleSet | urgency | campaign | donor | response
 */
export default function StatusBadge({ kind, value }) {
  const status = STATUS_SETS[kind]?.[value];
  return <span className={`badge badge--${status?.tone || "gray"}`}>{status?.label || value || "—"}</span>;
}
