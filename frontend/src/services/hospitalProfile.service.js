import { PROFILE_FIXTURE } from "./hospitalRequester.fixtures.js";
import api from "./api.js";

const USE_FIXTURES =
  typeof window === "undefined" ||
  import.meta.env.VITE_USE_FIXTURES === "true";

export async function getRequesterProfile() {
  if (!USE_FIXTURES) {
    const response = await api.get("/hospital_requester/profile");
    const {
      requester,
      hospital,
      assigned_bank: assignedBank,
      assigned_banks: assignedBanks = assignedBank ? [assignedBank] : [],
    } = response.data;
    return {
      hospital: {
        id: hospital.id,
        name: hospital.name,
        district: hospital.district,
        phone: hospital.phone,
      },
      assignedBank,
      assignedBanks,
      requester: {
        name: requester.full_name,
        email: requester.email,
        role: "Hospital Requester",
        status: requester.active ? "Active" : "Inactive",
      },
    };
  }

  return {
    ...structuredClone(PROFILE_FIXTURE),
    assignedBanks: [structuredClone(PROFILE_FIXTURE.assignedBank)],
  };
}
