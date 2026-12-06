import axios from "axios";

// One shared client: every request goes to the Rails API
const api = axios.create({
  baseURL: import.meta.env.VITE_API_URL,
  headers: { Accept: "application/json" },
  timeout: 10000, // give up after 10 seconds instead of waiting forever
});

export default api;
