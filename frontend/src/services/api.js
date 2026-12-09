import axios from "axios";

// ---------- Where the login token is kept (AD-5) ----------
// "Remember me" → localStorage (survives closing the browser).
// Otherwise    → sessionStorage (cleared when the tab is closed).
const TOKEN_KEY = "bbms_token";

export const tokenStore = {
  get() {
    try {
      return localStorage.getItem(TOKEN_KEY) || sessionStorage.getItem(TOKEN_KEY);
    } catch {
      return null; // storage blocked (private mode)
    }
  },
  set(token, remember) {
    try {
      tokenStore.clear();
      (remember ? localStorage : sessionStorage).setItem(TOKEN_KEY, token);
    } catch {
      // storage blocked: the user stays logged in until the page is refreshed
    }
  },
  clear() {
    try {
      localStorage.removeItem(TOKEN_KEY);
      sessionStorage.removeItem(TOKEN_KEY);
    } catch {
      // ignore
    }
  },
};

// ---------- One shared HTTP client ----------
// "/api/v1" goes to Vite, which forwards it to Rails (vite.config.js proxy).
const api = axios.create({
  baseURL: import.meta.env.VITE_API_URL || "/api/v1",
  headers: { Accept: "application/json" },
  timeout: 10000, // give up after 10 seconds instead of waiting forever
});

// Send the token with every request: "Authorization: Bearer <token>"
api.interceptors.request.use((config) => {
  const token = tokenStore.get();
  if (token) config.headers.Authorization = `Bearer ${token}`;
  return config;
});

// The server answered 401 = "not signed in" (expired, logged out elsewhere, disabled).
// Forget the token and tell the app, so it can show the login page.
let onUnauthorized = () => {};
export function setUnauthorizedHandler(handler) {
  onUnauthorized = handler;
}

api.interceptors.response.use(
  (response) => response,
  (error) => {
    // Login and logout handle their own 401s
    const url = error.config?.url || "";
    const isAuthRequest = url.startsWith("/auth/login") || url.startsWith("/auth/logout");
    if (error.response?.status === 401 && !isAuthRequest) {
      tokenStore.clear();
      onUnauthorized();
    }
    return Promise.reject(error);
  }
);

export default api;
