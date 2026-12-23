import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { AuthContext } from "./AuthContext";
import { setUnauthorizedHandler } from "../services/api";
import * as authService from "../services/auth.service";
import useToast from "../controllers/useToast";

export default function AuthProvider({ children }) {
  const [user, setUser] = useState(null);
  // false until we know whether a saved token is still valid
  const [ready, setReady] = useState(false);
  const toast = useToast();
  const userRef = useRef(null); // the current user, readable inside the 401 handler
  useEffect(() => {
    userRef.current = user;
  }, [user]);

  useEffect(() => {
    // Any 401 from the API (expired, logged out elsewhere, disabled) logs the user out here too
    setUnauthorizedHandler(() => {
      if (userRef.current) toast.info("Your session has ended", "Please log in again to continue.");
      setUser(null);
    });

    // Page load / refresh: if a token was saved, ask the API who it belongs to
    authService
      .fetchCurrentUser()
      .then(setUser)
      .catch(() => setUser(null))
      .finally(() => setReady(true));
  }, [toast]);

  const login = useCallback(async (credentials) => {
    const loggedIn = await authService.login(credentials);
    setUser(loggedIn);
    return loggedIn;
  }, []);

  const register = useCallback(async (form) => {
    const created = await authService.register(form);
    setUser(created);
    return created;
  }, []);

  const logout = useCallback(async () => {
    await authService.logout();
    setUser(null);
  }, []);

  // After "My profile" is saved: update the name / picture shown everywhere
  const updateUser = useCallback((changes) => {
    setUser((current) => (current ? { ...current, ...changes } : current));
  }, []);

  const value = useMemo(
    () => ({ user, ready, login, register, logout, updateUser }),
    [user, ready, login, register, logout, updateUser]
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}
