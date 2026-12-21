import { useContext, useState } from "react";
import { Navigate, useNavigate } from "react-router-dom";
import { AuthContext } from "../../context/AuthContext.js";
import "./LoginPage.css";

export default function LoginPage() {
  const auth = useContext(AuthContext); const navigate = useNavigate();
  const [email, setEmail] = useState(""); const [password, setPassword] = useState(""); const [remember, setRemember] = useState(false); const [error, setError] = useState(""); const [submitting, setSubmitting] = useState(false);
  const homeFor = (role) => role === "technician" ? "/technician/dashboard" : role === "hospital_requester" ? "/hospital/dashboard" : "/unsupported";
  if (!auth.loading && auth.user) return <Navigate to={homeFor(auth.user.role)} replace />;
  async function submit(event) { event.preventDefault(); setError(""); setSubmitting(true); try { const user = await auth.login(email, password, remember); navigate(homeFor(user.role), { replace: true }); } catch (requestError) { setError(requestError.response?.data?.error || "Sign-in failed. Check your email and password."); } finally { setSubmitting(false); } }
  return <main className="login-page"><form className="login-card" onSubmit={submit}><div className="login-brand"><strong>BBDMS</strong><span>Blood Bank & Donor Management System</span></div><h1>Sign in</h1><p>Use your synthetic development account.</p>{error && <div className="login-error" role="alert">{error}</div>}<label>Email<input type="email" value={email} onChange={(e) => setEmail(e.target.value)} required autoComplete="username" /></label><label>Password<input type="password" value={password} onChange={(e) => setPassword(e.target.value)} required autoComplete="current-password" /></label><label className="login-remember"><input type="checkbox" checked={remember} onChange={(e) => setRemember(e.target.checked)} /> Remember me</label><button type="submit" disabled={submitting}>{submitting ? "Signing in…" : "Sign in"}</button><small>Requester: requester@bbms.test · Technician: technician@bbms.test</small></form></main>;
}
