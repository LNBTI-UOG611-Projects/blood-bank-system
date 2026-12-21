import { useEffect, useMemo, useState } from "react";
import { getCurrentUser, login as loginRequest, logout as logoutRequest } from "../services/auth.service.js";
import { tokenStore } from "../services/api.js";
import { registerSponsor as registerSponsorRequest } from "../services/sponsor.service.js";
import { AuthContext } from "./AuthContext.js";

export function AuthProvider({ children }) {
  const [initialToken] = useState(() => tokenStore.get());
  const [user, setUser] = useState(null);
  const [loading, setLoading] = useState(() => Boolean(initialToken));

  useEffect(() => {
    if (!initialToken) return;
    getCurrentUser().then(setUser).catch(() => tokenStore.clear()).finally(() => setLoading(false));
  }, [initialToken]);

  const value = useMemo(() => ({
    user,
    loading,
    async login(email, password, remember) {
      const authenticated = await loginRequest(email, password, remember);
      setUser(authenticated);
      return authenticated;
    },
    async registerSponsor(details, remember) {
      const registration = await registerSponsorRequest(details, remember);
      setUser(registration.user);
      return registration.user;
    },
    async logout() { await logoutRequest(); setUser(null); },
  }), [user, loading]);

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}
