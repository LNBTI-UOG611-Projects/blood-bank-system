import { useContext } from "react";
import { useNavigate } from "react-router-dom";
import { AuthContext } from "../context/AuthContext.js";

export default function RoleUnavailablePage() {
  const auth = useContext(AuthContext);
  const navigate = useNavigate();
  async function signOut() { if (auth.user) await auth.logout(); navigate("/login", { replace: true }); }
  return <main className="login-page"><section className="login-card"><h1>Role area not installed</h1><p>This branch currently contains the Hospital Requester and Blood Bank Technician areas. Other team role pages will be added during integration.</p><button type="button" onClick={signOut}>Return to sign in</button></section></main>;
}
