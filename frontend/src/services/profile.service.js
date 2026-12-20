import { PROFILE_FIXTURE } from "./hospitalRequester.fixtures.js";

export async function getRequesterProfile() {
  return structuredClone(PROFILE_FIXTURE);
}
