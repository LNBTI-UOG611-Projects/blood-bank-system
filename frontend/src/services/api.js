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
  // New token after a password change: keep it where the old one was ("Remember me" or not)
  replace(token) {
    let remembered;
    try {
      remembered = Boolean(localStorage.getItem(TOKEN_KEY));
    } catch {
      remembered = false; // storage blocked
    }
    tokenStore.set(token, remembered);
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
  baseURL: import.meta.env?.VITE_API_URL || "/api/v1",
  headers: { Accept: "application/json" },
  timeout: 20000, // give up after 20 seconds instead of waiting forever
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

// Safe to send twice: reading data (GET) and logging in.
// Never repeat a create/update, because the first one may have worked slowly.
function canRetry(config) {
  return config && !config._retried && (config.method === "get" || config.url?.startsWith("/auth/login"));
}

api.interceptors.response.use(
  (response) => response,
  (error) => {
    // No answer at all (slow first connection, Wi-Fi blip): try once more after 1 second
    if (!error.response && canRetry(error.config)) {
      error.config._retried = true;
      return new Promise((resolve) => setTimeout(resolve, 1000)).then(() => api(error.config));
    }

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
