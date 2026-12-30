import api, { tokenStore } from "./api";

// The API uses snake_case (full_name); the React app uses camelCase (fullName).
function toAppUser(apiUser) {
  return {
    id: apiUser.id,
    email: apiUser.email,
    fullName: apiUser.full_name,
    role: apiUser.role, // "donor", "technician", ... (same strings as the database)
    institution: apiUser.institution, // null for donors, sponsors and the admin
    avatar: apiUser.avatar || null, // small picture (data URL) or null
  };
}

/** POST /auth/login → { token, user }  (FR-01) */
export async function login({ email, password, remember }) {
  const { data } = await api.post("/auth/login", { email, password });
  tokenStore.set(data.token, remember);
  return toAppUser(data.user);
}

/** POST /auth/register → { token, user }  — donors and sponsors only (FR-02, FR-07, FR-11) */
export async function register(form) {
  if (form.role === "sponsor") return registerSponsor(form);
  const { fullName, email, password, confirmPassword, role } = form;
  const { data } = await api.post("/auth/register", {
    user: {
      full_name: fullName,
      email,
      password,
      password_confirmation: confirmPassword,
      role,
    },
  });
  tokenStore.set(data.token, false);
  return toAppUser(data.user);
}

/** POST /auth/register/sponsor: the account AND its sponsor details together, so the sponsor pages open at once (FR-11). */
async function registerSponsor(form) {
  const isOrganisation = form.sponsorType === "organisation";
  const { data } = await api.post("/auth/register/sponsor", {
    sponsor: {
      email: form.email,
      password: form.password,
      password_confirmation: form.confirmPassword,
      full_name: form.fullName,
      contact_person: form.fullName,
      sponsor_type: form.sponsorType,
      organisation_name: isOrganisation ? form.organisationName.trim() : null,
      phone: form.phone.replace(/\s/g, ""),
    },
  });
  tokenStore.set(data.token, false);
  return toAppUser(data.user);
}

/** GET /auth/me → { user }  — restores the session after a page refresh */
export async function fetchCurrentUser() {
  if (!tokenStore.get()) return null;
  const { data } = await api.get("/auth/me");
  return toAppUser(data.user);
}

/** DELETE /auth/logout — every token for this user stops working (AD-5) */
export async function logout() {
  try {
    await api.delete("/auth/logout");
  } catch {
    // offline or already logged out: still log out on this device
  } finally {
    tokenStore.clear();
  }
}

/** A message people can read, from any failed request. */
export function errorMessage(error, fallback = "Something went wrong. Please try again.") {
  if (!error.response) return "Cannot reach the server. Check that the backend is running.";
  return error.response.data?.error || fallback;
}

// 422 answers look like { errors: { email: ["Email has already been taken"] } }.
// Rename the API's fields to the form's fields and keep the first message of each.
const FORM_FIELD = {
  full_name: "fullName",
  password_confirmation: "confirmPassword",
  contact_person: "fullName",
  organisation_name: "organisationName",
  sponsor_type: "sponsorType",
};

export function fieldErrors(error) {
  const apiErrors = error.response?.data?.errors || {};
  return Object.fromEntries(
    Object.entries(apiErrors).map(([field, messages]) => [FORM_FIELD[field] || field, messages[0]])
  );
}
