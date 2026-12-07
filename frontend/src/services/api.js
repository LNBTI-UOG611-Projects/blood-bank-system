import axios from "axios";

// One shared client. "/api/v1" goes to Vite, which forwards it to Rails.
const api = axios.create({
  baseURL: import.meta.env.VITE_API_URL || "/api/v1",
  headers: { Accept: "application/json" },
  timeout: 10000, // give up after 10 seconds instead of waiting forever
});

export default api;
