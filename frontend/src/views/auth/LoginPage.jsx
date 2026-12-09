import { useRef, useState } from "react";
import { Link, Navigate, useLocation, useNavigate } from "react-router-dom";
import AuthLayout from "../../layouts/AuthLayout";
import FormField from "../../components/FormField";
import PasswordInput from "../../components/PasswordInput";
import Checkbox from "../../components/Checkbox";
import Icon from "../../components/Icon";
import { validateLogin } from "../../utils/validators";
import useAuth from "../../controllers/useAuth";
import useToast from "../../controllers/useToast";
import { errorMessage } from "../../services/auth.service";
import { ROLES, dashboardPath } from "../../utils/roles";
import { DEMO_ACCOUNTS, DEMO_PASSWORD } from "../../utils/demoAccounts";
import "./LoginPage.css";

export default function LoginPage() {
  const { user, login } = useAuth();
  const toast = useToast();
  const navigate = useNavigate();
  const location = useLocation();

  const [form, setForm] = useState({ email: "", password: "", remember: false });
  const [errors, setErrors] = useState({});
  const [loading, setLoading] = useState(false);
  const passwordRef = useRef(null);

  // Already logged in? Go straight to your dashboard.
  if (user) return <Navigate to={dashboardPath(user.role)} replace />;

  const update = (e) => {
    const { name, value, type, checked } = e.target;
    setForm((f) => ({ ...f, [name]: type === "checkbox" ? checked : value }));
    if (errors[name]) setErrors((err) => ({ ...err, [name]: undefined }));
  };

  const fillDemo = (email) => {
    setForm((f) => ({ ...f, email, password: DEMO_PASSWORD }));
    setErrors({});
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const found = validateLogin(form);
    setErrors(found);
    if (Object.keys(found).length) return;

    setLoading(true);
    try {
      const loggedIn = await login(form);
      toast.success(`Welcome back, ${loggedIn.fullName.split(" ")[0]}!`, "You have logged in successfully.");
      // Back to the page they tried to open, if it belongs to their role; else their dashboard
      const home = dashboardPath(loggedIn.role);
      const wanted = location.state?.from;
      navigate(wanted && wanted.startsWith(home) ? wanted : home, { replace: true });
    } catch (err) {
      // 401 → "Invalid email or password", 429 → "Too many login attempts…" (from the API)
      toast.error("Login failed", errorMessage(err));
      setLoading(false);
      // Clear the password and put the cursor back, ready for another try
      setForm((f) => ({ ...f, password: "" }));
      passwordRef.current?.focus();
    }
  };

  return (
    <AuthLayout
      headline="Every drop counts."
      text="Manage donors, camps, testing and blood stock in one place, so the right blood reaches the right patient on time."
    >
      <h2 className="auth-title">Welcome back</h2>
      <p className="auth-subtitle">Log in to continue to your dashboard.</p>

      <form className="auth__form" onSubmit={handleSubmit} noValidate>
        <FormField
          label="Email"
          name="email"
          type="email"
          autoComplete="username"
          placeholder="name@email.com"
          icon="mail"
          autoFocus
          value={form.email}
          onChange={update}
          error={errors.email}
        />
        <PasswordInput
          name="password"
          autoComplete="current-password"
          placeholder="Enter your password"
          ref={passwordRef}
          value={form.password}
          onChange={update}
          error={errors.password}
        />

        <div className="auth-row">
          <Checkbox label="Remember me" name="remember" checked={form.remember} onChange={update} />
          <Link to="/forgot-password" className="text-link">
            Forgot password?
          </Link>
        </div>

        <button type="submit" className="btn btn--primary btn--lg btn--block" disabled={loading}>
          {loading ? (
            <>
              <span className="spinner" aria-hidden="true" /> Logging in…
            </>
          ) : (
            <>
              <Icon name="log-in" /> Log in
            </>
          )}
        </button>
      </form>

      <p className="auth-switch">
        New donor or sponsor?{" "}
        <Link to="/register" className="text-link">
          Create an account
        </Link>
      </p>

      {/* Development only: Vite removes this block from production builds */}
      {import.meta.env.DEV && (
        <details className="demo-accounts">
          <summary>
            <span>
              <strong>Try a demo account</strong>
              <small>Synthetic users for testing · development only</small>
            </span>
            <Icon name="chevron-down" className="demo-accounts__chevron" />
          </summary>
          <p>
            Password for all: <code>{DEMO_PASSWORD}</code>. Choose a role, then press <strong>Log in</strong>.
          </p>
          <ul>
            {DEMO_ACCOUNTS.map((demo) => (
              <li key={demo.email}>
                <button type="button" onClick={() => fillDemo(demo.email)}>
                  <span>{ROLES[demo.role].label}</span>
                  <code>{demo.email}</code>
                </button>
              </li>
            ))}
          </ul>
        </details>
      )}
    </AuthLayout>
  );
}
