import api from "./api";

// GET /api/v1/health
export async function getHealth() {
  const response = await api.get("/health");
  return response.data;
}
