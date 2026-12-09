import Icon from "./Icon";
import "./PasswordStrength.css";

// The same rules the form checks before sending (and the server's 8-character minimum)
const RULES = [
  { label: "At least 8 characters", test: (p) => p.length >= 8 },
  { label: "A letter", test: (p) => /[A-Za-z]/.test(p) },
  { label: "A number", test: (p) => /\d/.test(p) },
  { label: "A symbol (optional, makes it stronger)", test: (p) => /[^A-Za-z0-9]/.test(p), optional: true },
];

const LEVELS = ["Too weak", "Weak", "Good", "Strong"];

/** Live checklist under the password field, so people see the rules before they submit. */
export default function PasswordStrength({ password }) {
  if (!password) return null;

  const passed = RULES.map((rule) => rule.test(password));
  const required = RULES.filter((r) => !r.optional).every((r) => r.test(password));
  const score = !required ? Math.min(passed.filter(Boolean).length - 1, 1) : password.length >= 12 && passed[3] ? 3 : 2;
  const level = Math.max(score, 0);

  return (
    <div className={`strength strength--${level}`} aria-live="polite">
      <div className="strength__bar" aria-hidden="true">
        {[0, 1, 2, 3].map((i) => (
          <span key={i} className={i <= level ? "is-on" : ""} />
        ))}
      </div>
      <p className="strength__label">Password strength: {LEVELS[level]}</p>
      <ul className="strength__rules">
        {RULES.map((rule, i) => (
          <li key={rule.label} className={passed[i] ? "is-met" : ""}>
            <Icon name={passed[i] ? "check" : "x"} /> {rule.label}
          </li>
        ))}
      </ul>
    </div>
  );
}
