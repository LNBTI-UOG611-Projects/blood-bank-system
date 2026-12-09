import Logo from "../components/Logo";
import "./AuthLayout.css";

const STATS = [
  { value: "8", label: "Blood groups tracked" },
  { value: "24/7", label: "Hospital requests" },
  { value: "SMS", label: "Camp alerts" },
];

/**
 * Split screen used by Login, Register and Forgot password.
 * Desktop: red brand panel on the left, form on the right.
 * Below 900px the panel turns into a short red header above the form.
 */
export default function AuthLayout({ headline, text, children }) {
  return (
    <div className="auth">
      <aside className="auth__panel">
        {/* Decorative drops in the background (hidden from screen readers) */}
        <svg className="auth__drops" viewBox="0 0 400 400" aria-hidden="true">
          <path d="M300 40s-70 78-70 130a70 70 0 0 0 140 0c0-52-70-130-70-130Z" />
          <path d="M120 230s-40 45-40 75a40 40 0 0 0 80 0c0-30-40-75-40-75Z" />
          <path d="M330 280s-22 25-22 41a22 22 0 0 0 44 0c0-16-22-41-22-41Z" />
        </svg>
        <Logo variant="light" />
        <div className="auth__panel-body">
          <h1 className="auth__headline">{headline}</h1>
          <p className="auth__text">{text}</p>
          <ul className="auth__stats">
            {STATS.map((s) => (
              <li key={s.label}>
                <strong>{s.value}</strong>
                <span>{s.label}</span>
              </li>
            ))}
          </ul>
        </div>
        <p className="auth__footnote">Sri Lankan blood bank network · Sample prototype</p>
      </aside>

      <main className="auth__main">
        <div className="auth__form auth__card">{children}</div>
      </main>
    </div>
  );
}
