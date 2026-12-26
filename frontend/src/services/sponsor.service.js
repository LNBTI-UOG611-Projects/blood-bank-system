import api, { tokenStore } from "./api.js";

export async function registerSponsor(details, remember = false) {
  const response = await api.post("/auth/register/sponsor", { sponsor: details });
  tokenStore.set(response.data.token, remember);
  return response.data;
}

export async function getSponsorDashboard() {
  const response = await api.get("/sponsor/dashboard");
  return response.data;
}

export async function listPublishedCamps(filters = {}) {
  const response = await api.get("/sponsor/camps", { params: filters });
  return response.data.camps;
}

export async function getPublishedCamp(id) {
  const response = await api.get(`/sponsor/camps/${id}`);
  return response.data.camp;
}

export async function listSponsorOffers(status) {
  const response = await api.get("/sponsor/offers", {
    params: status ? { status } : {},
  });
  return response.data.offers;
}

export async function getSponsorOffer(id) {
  const response = await api.get(`/sponsor/offers/${id}`);
  return response.data.offer;
}

export async function createSponsorOffer(details) {
  const response = await api.post("/sponsor/offers", { offer: details });
  return response.data.offer;
}

export async function updateSponsorOffer(id, details) {
  const response = await api.patch(`/sponsor/offers/${id}`, { offer: details });
  return response.data.offer;
}

export async function withdrawSponsorOffer(id, reason) {
  const response = await api.post(`/sponsor/offers/${id}/withdraw`, { reason });
  return response.data.offer;
}

export async function getSponsorProfile() {
  const response = await api.get("/sponsor/profile");
  return response.data;
}

export async function updateSponsorProfile(details) {
  const response = await api.patch("/sponsor/profile", { sponsor: details });
  return response.data;
}
