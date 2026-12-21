import api, { tokenStore } from "./api.js";

export async function login(email, password, remember = false) {
  const response = await api.post("/auth/login", { email, password });
  tokenStore.set(response.data.token, remember);
  return response.data.user;
}

export async function getCurrentUser() {
  const response = await api.get("/auth/me");
  return response.data.user;
}

export async function logout() {
  try {
    await api.delete("/auth/logout");
  } finally {
    tokenStore.clear();
  }
}
