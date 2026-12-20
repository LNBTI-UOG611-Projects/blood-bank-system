import {
  ASSIGNED_BANK,
  STOCK_FIXTURE,
} from "./hospitalRequester.fixtures.js";

const BLOOD_GROUPS = ["A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"];

export async function getAssignedBankStock(componentType = "red_cells") {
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
