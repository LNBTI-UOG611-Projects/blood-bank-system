import axios from "axios";

const TOKEN_KEY = "bbms_token";

export const tokenStore = {
  get() {
    try {
      return localStorage.getItem(TOKEN_KEY) || sessionStorage.getItem(TOKEN_KEY);
    } catch {
      return null;
    }
  },
  set(token, remember = false) {
    try {
      tokenStore.clear();
      (remember ? localStorage : sessionStorage).setItem(TOKEN_KEY, token);
    } catch {
      // Storage can be unavailable in strict private-browsing modes.
    }
  },
  clear() {
    try {
      localStorage.removeItem(TOKEN_KEY);
      sessionStorage.removeItem(TOKEN_KEY);
    } catch {
      // Nothing to clear when storage is unavailable.
    }
  },
};

const api = axios.create({
  baseURL: import.meta.env?.VITE_API_URL || "/api/v1",
  headers: { Accept: "application/json" },
  timeout: 20000,
});

api.interceptors.request.use((config) => {
  const token = tokenStore.get();
  if (token) config.headers.Authorization = `Bearer ${token}`;
  return config;
});

export default api;
