import "./ui.css";

/** "O-" shown as a small red pill. size: "md" | "lg". */
export default function BloodGroupChip({ group, size = "md" }) {
  if (!group) return null;
  return (
    <span className={`blood-chip${size === "lg" ? " blood-chip--lg" : ""}`} aria-label={`Blood group ${group}`}>
      {group.replace("-", "−")}
    </span>
  );
}
