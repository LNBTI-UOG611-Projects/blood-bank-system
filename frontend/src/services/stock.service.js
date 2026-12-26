import {
  ASSIGNED_BANK,
  STOCK_FIXTURE,
} from "./hospitalRequester.fixtures.js";
import api from "./api.js";

const USE_FIXTURES =
  typeof window === "undefined" ||
  import.meta.env.VITE_USE_FIXTURES === "true";

const BLOOD_GROUPS = ["A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"];

export async function getAssignedBankStock(componentType = "red_cells", bloodBankId) {
  if (!USE_FIXTURES) {
    const response = await api.get("/hospital_requester/stock", {
      params: { component_type: componentType, blood_bank_id: bloodBankId },
    });
    return {
      assignedBank: response.data.assigned_bank,
      componentType: response.data.component_type,
      updatedAt: response.data.updated_at ?? new Date().toISOString(),
      counts: response.data.counts.map((item) => ({
        bloodGroup: item.blood_group,
        availableUnits: item.available_units,
      })),
    };
  }

  const values = STOCK_FIXTURE.components[componentType];
  if (!values) {
    const error = new Error("Stock is unavailable for that component.");
    error.status = 422;
    throw error;
  }

  return {
    assignedBank: { ...ASSIGNED_BANK },
    componentType,
    updatedAt: STOCK_FIXTURE.updatedAt,
    counts: BLOOD_GROUPS.map((bloodGroup, index) => ({
      bloodGroup,
      availableUnits: values[index],
    })),
  };
}
