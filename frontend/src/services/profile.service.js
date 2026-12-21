import { PROFILE_FIXTURE } from "./hospitalRequester.fixtures.js";
import api from "./api.js";

const USE_FIXTURES =
  typeof window === "undefined" ||
  import.meta.env.VITE_USE_FIXTURES === "true";

export async function getRequesterProfile() {
  if (!USE_FIXTURES) {
    const response = await api.get("/hospital_requester/profile");
    const { requester, hospital, assigned_bank: assignedBank } = response.data;
    return {
      hospital: {
        id: hospital.id,
        name: hospital.name,
        district: hospital.district,
        phone: hospital.phone,
        address: "Not recorded",
      },
      assignedBank,
      requester: {
        name: requester.full_name,
        email: requester.email,
        role: "Hospital Requester",
        status: requester.active ? "Active" : "Inactive",
      },
    };
  }

  return structuredClone(PROFILE_FIXTURE);
}
