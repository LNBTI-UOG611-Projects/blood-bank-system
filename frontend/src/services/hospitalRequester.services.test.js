import assert from "node:assert/strict";
import test from "node:test";
import { getRequesterProfile } from "./hospitalProfile.service.js";
import {
  cancelRequest,
  createRequest,
  getRequest,
  listRequests,
  mapApiErrors,
  mapApiRequest,
} from "./requests.service.js";
import { getAssignedBankStock } from "./stock.service.js";

test("request services cover creation, privacy validation and idempotency", async () => {
  const before = await listRequests();
  const payload = {
    ward: "Ward 4",
    bloodBankId: "bank-001",
    referenceCode: "WARD4-DEMO",
    neededBy: "2099-12-21T10:00",
    bloodGroup: "A+",
    componentType: "red_cells",
    quantityRequested: 2,
    urgency: "high",
    note: "Synthetic operational request",
  };

  const created = await createRequest(payload, { idempotencyKey: "test-key" });
  const duplicate = await createRequest(payload, { idempotencyKey: "test-key" });
  const after = await listRequests();

  assert.equal(created.id, duplicate.id);
  assert.equal(created.status, "submitted");
  assert.equal(created.quantityRemaining, 2);
  assert.equal(after.length, before.length + 1);
  assert.deepEqual(await getRequest(created.id), created);

  await assert.rejects(
    createRequest({
      ...payload,
      quantityRequested: 0,
      referenceCode: "patient-123456789V",
    }),
    (error) =>
      error.status === 422 &&
      Boolean(error.fieldErrors.quantityRequested) &&
      Boolean(error.fieldErrors.referenceCode),
  );
});

test("cancellation requires a reason and preserves request history", async () => {
  await assert.rejects(cancelRequest("1046"), (error) => error.status === 422);
  const cancelled = await cancelRequest("1046", "Synthetic request no longer needed");
  const cancellationRequested = await cancelRequest("1042", "Synthetic allocation review");

  assert.equal(cancelled.status, "cancelled");
  assert.equal(cancelled.history.at(-1).status, "cancelled");
  assert.equal(cancellationRequested.status, "cancellation_requested");
  assert.equal(
    cancellationRequested.history.at(-1).status,
    "cancellation_requested",
  );
  await assert.rejects(cancelRequest("1038", "Synthetic test"), (error) => error.status === 409);
  assert.equal((await getRequest("1038")).status, "fulfilled");
});

test("stock service exposes only assigned-bank aggregate counts", async () => {
  const stock = await getAssignedBankStock("platelets");

  assert.equal(stock.componentType, "platelets");
  assert.equal(stock.counts.length, 8);
  assert.ok(stock.counts.every((item) => Number.isInteger(item.availableUnits)));
  assert.ok(stock.counts.every((item) => !Object.hasOwn(item, "unitId")));
  assert.ok(stock.counts.every((item) => !Object.hasOwn(item, "donor")));
});

test("profile service returns read-only requester and institution context", async () => {
  const profile = await getRequesterProfile();

  assert.equal(profile.requester.role, "Hospital Requester");
  assert.equal(profile.hospital.id, "hospital-001");
  assert.equal(profile.assignedBank.id, "bank-001");
  assert.equal(profile.assignedBanks.length, 1);
  assert.equal(Object.hasOwn(profile, "password"), false);
});

test("API response and validation fields map to the React model", () => {
  const mapped = mapApiRequest({
    id: 7,
    submitted_at: "2026-12-21T10:00:00Z",
    needed_by: "2026-12-22T10:00:00Z",
    blood_group: "O-",
    component_type: "red_cells",
    quantity_requested: 2,
    quantity_reserved: 1,
    quantity_issued: 0,
    quantity_remaining: 1,
    urgency: "high",
    status: "partially_reserved",
    history: [{ status: "submitted", at: "2026-12-21T10:00:00Z" }],
  });
  assert.equal(mapped.quantityRemaining, 1);
  assert.equal(mapped.history[0].status, "submitted");
  assert.deepEqual(
    mapApiErrors({ quantity_requested: ["must be greater than 0"] }),
    { quantityRequested: "must be greater than 0" },
  );
});
