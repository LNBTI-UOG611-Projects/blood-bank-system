import { Link } from "react-router-dom";
import AuthLayout from "../../layouts/AuthLayout";

/**
 * FR-02: account recovery is a reset done by the Admin, never by revealing a password.
 * (Architecture §4.3: the Admin issues a one-time temporary password.) Self-service email
 * reset is not part of v1, so this page explains what to do instead of showing a form.
 */
export default function ForgotPasswordPage() {
  return (
    <AuthLayout
      headline="Locked out? We'll help."
      text="Passwords are never sent or shown. An administrator can give you a new temporary one."
    >
      <h2 className="auth-title">Forgot your password?</h2>

      <div className="alert alert--info" role="status">
        <strong>Ask your administrator to reset it</strong>
        Contact the system administrator at your blood bank or hospital. They will give you a
        one-time temporary password, which you change after logging in.
      </div>

      <p className="auth-switch">
        Remembered it?{" "}
        <Link to="/login" className="text-link">
          Back to log in
        </Link>
      </p>
    </AuthLayout>
  );
}
