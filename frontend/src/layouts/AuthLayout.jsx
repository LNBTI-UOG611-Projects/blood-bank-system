import { Link } from "react-router-dom";
import Logo from "../components/Logo";
import Icon from "../components/Icon";
import BloodAnimation from "../components/BloodAnimation";
import "./AuthLayout.css";

const FACTS = ["8 blood groups", "24/7 hospital requests", "SMS camp alerts"];

/**
 * Login, Register and Forgot password: one box in the middle of the page.
 * Left: red panel with the blood-drop animation and a short message.
 * Right: the form, with a ✕ to go back to the home page.
 * On phones the red panel becomes a short header above the form.
 */
export default function AuthLayout({ headline, text, children }) {
  return (
    <div className="auth">
      <div className="auth__box">
        <aside className="auth__visual">
          <Logo variant="light" />
          <div className="auth__anim">
            <BloodAnimation />
          </div>
          <div className="auth__message">
            <h1 className="auth__headline">{headline}</h1>
            <span className="auth__rule" aria-hidden="true" />
            <p className="auth__text">{text}</p>
          </div>
          <ul className="auth__facts">
            {FACTS.map((fact) => (
              <li key={fact}>{fact}</li>
            ))}
          </ul>
        </aside>

        <main className="auth__main">
          <Link to="/" className="auth__close" aria-label="Back to the home page">
            <Icon name="x" />
          </Link>
          <div className="auth__content">{children}</div>
        </main>
      </div>
      <p className="auth__footnote">Sri Lankan blood bank network · Synthetic data only</p>
    </div>
  );
}
