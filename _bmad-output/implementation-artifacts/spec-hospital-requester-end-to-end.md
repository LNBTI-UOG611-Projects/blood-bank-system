---
title: 'Hospital Requester end-to-end workflows'
type: 'feature'
created: '2026-12-09'
status: 'in-progress'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: '55b58b40f8cf8a54541672ca152cffeb2e731c4f'
context:
  - '_bmad-output/planning-artifacts/prds/prd-blood-bank-management-system-2026-11-18/prd.md'
  - '_bmad-output/planning-artifacts/architecture/architecture-blood-bank-management-system-2026-12-06/ARCHITECTURE.md'
  - '_bmad-output/planning-artifacts/ux-designs/ux-Blood-Bank-Management-System-2026-11-27/EXPERIENCE.md'
  - '_bmad-output/planning-artifacts/ux-designs/ux-Blood-Bank-Management-System-2026-11-27/DESIGN.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The repository has only a health-check UI/API, so a Hospital Requester cannot submit or track blood requests, see assigned-bank aggregate stock, or view their account context. The supplied wireframes also conflict with approved terminology, privacy boundaries, and the shared database contract.

**Approach:** Build the five Hospital Requester screens in React and the matching Rails `/api/v1` resources, preserving the wireframes' visual direction while correcting their unsafe or obsolete details. Work in two safe stages: implement the UI/API contract now, then connect and verify persistence only after the team leader's approved authentication and shared-schema migrations are merged from `main`.

## Boundaries & Constraints

**Always:** Use the PDF's exact `blood_requests`, `hospital_bank_links`, `blood_units`, institutions, and users column/value names. Scope every response to `current_user.institution_id`; expose only assigned-bank aggregate stock and the requester's hospital requests. Use `high`/`standard`, positive integer quantities, optional non-identifying `reference_code`, all 11 approved request states, remaining quantity, freshness times, accessible labels, responsive layouts, synthetic data, and Rails-side authorization/auditing. Reuse the team's shared authentication, router, `DashboardLayout`, design tokens, global styles, providers, and API client after they are merged to `main`; keep role-owned code in predictable `views/hospitalRequester`, `components/hospitalRequester`, and `services` paths. Teach the React → Rails → PostgreSQL data flow as each layer is implemented.

**Never:** Create or edit database migrations; use Supabase Auth/SDK/Data API; place credentials in Git; duplicate or replace shared routing, layout, authentication, provider, theme, token, or global-style infrastructure inside role-specific files; expose patient/donor identity, unit codes/IDs, screening details, other hospitals' requests, or unassigned-bank stock; imply compatibility or clinical decisions; let a requester reserve/issue/override priority; make hospital master data editable; invent notifications or clinical policy; implement the deferred Technician role in this spec.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Create request | Assigned bank, ward, optional reference/note, needed-by, blood group, component, integer quantity, High/Standard | One `submitted` request owned by the user's hospital; dashboard/list refresh | Inline 422 errors; no partial record or duplicate retry |
| Read requests | Authenticated requester | Only own-hospital requests, with requested/reserved/issued/remaining counts and truthful lifecycle | 401/403/404 without cross-scope disclosure |
| View stock | Assigned bank and component | Aggregate count of currently available units by blood group plus freshness time | Empty/loading/error states; never fall back to other banks |
| Cancel | Request in a permitted state | Immediate cancellation only when allowed; otherwise `cancellation_requested` | Reject issued/unauthorized/stale transitions without mutation |

</frozen-after-approval>

## Code Map

- `frontend/src/App.jsx`, `frontend/src/main.jsx`, `frontend/src/routes/`, `frontend/src/layouts/DashboardLayout.jsx`, `frontend/src/theme/` -- shared infrastructure owned by the authentication/UI integration; reuse it after it reaches `main` and avoid role-specific replacements.
- `frontend/src/services/api.js` -- reuse the shared Axios `/api/v1` client and its shared authentication handling.
- `frontend/src/views/hospitalRequester/` -- add Dashboard, New Request, My Requests/detail, Blood Stock, and read-only Profile pages within the shared dashboard shell.
- `frontend/src/components/hospitalRequester/` -- reusable UI that belongs specifically to the Hospital Requester role.
- `frontend/src/services/requests.service.js`, `stock.service.js`, `profile.service.js` -- isolate API calls and response mapping from views.
- `backend/config/routes.rb`, `backend/app/controllers/api/v1/` -- add requester-scoped REST endpoints following existing JSON/status conventions.
- `backend/app/models/` and `backend/app/services/` -- add associations, validation, aggregate stock query, request creation/cancellation, and audit transactions after approved schema/auth lands.
- `backend/test/` -- add model/service/request tests using local PostgreSQL only, never Supabase.
- `docs/SUPABASE.md` -- operational contract only; do not change or bypass it.

## Tasks & Acceptance

**Execution:**
- [ ] Shared frontend integration -- after the approved authentication/UI work reaches `main`, merge `main` into `dev/migara` and verify its router, providers, `DashboardLayout`, tokens, global styles, and API client before adding role code.
- [ ] `frontend/src/views/hospitalRequester/`, `frontend/src/components/hospitalRequester/`, and `frontend/src/services/` -- implement all five corrected wireframe flows inside the shared conventions, using synthetic development fixtures until Rails persistence is available.
- [ ] `backend/app/models/`, `services/`, `controllers/api/v1/`, `config/routes.rb` -- after approved migrations/auth are merged, implement scoped requests, assigned-bank stock, read-only profile, cancellation, and same-transaction audit writes without adding migrations.
- [ ] `backend/test/` and frontend checks -- cover the matrix, two-bank/two-hospital isolation, validation, stale/duplicate requests, and privacy redaction.

**Acceptance Criteria:**
- Given a Hospital Requester on desktop or mobile, when they navigate the role area, then all five pages match the established visual direction and remain keyboard/touch operable.
- Given two hospitals and two banks, when requester A queries by list, detail, search, dashboard, stock, or direct ID, then no data belonging outside A's hospital/assigned bank is returned.
- Given a valid submission, when it succeeds, then the UI shows the persisted request and exact approved lifecycle/count fields without claiming approval or availability guarantees.
- Given any Hospital Requester response, when inspected, then it contains no patient/donor identity, unit identifier, screening detail, or clinical compatibility claim.

## Implementation Notes

- 2026-12-20: Added frontend request, stock, and profile service boundaries backed by centralized synthetic fixtures. All five requester views now expose loading/error/empty behavior, and the temporary preview navigation supports dashboard quick actions and redirects a successful request to My Requests.
- 2026-12-20 verification: `npm run lint`, `npm test`, `npm run build`, and `git diff --check` pass. Four service tests cover valid creation, field/privacy validation, idempotent submission, cancellation state changes, aggregate stock privacy, and read-only profile context.
- Backend and shared-layout integration remain blocked because the approved schema migration, authentication, router, `DashboardLayout`, and shared API client implementation exist on teammate development branches but have not been merged into `main`. Per the team contract, this branch does not copy or create those migrations.

## Spec Change Log

## Review Triage Log

## Verification

**Commands:**
- `cd frontend && npm run lint && npm run build` -- expected: no lint/build errors.
- `cd backend && bin/rails test` -- expected: requester model/service/request tests pass against local test PostgreSQL.
- `git diff --check` -- expected: no whitespace errors.

**Manual checks (if no CLI):**
- Compare all five pages with wireframes at desktop and narrow widths; confirm corrected labels, read-only profile, assigned-bank-only stock, full request states/counts, and synthetic/prototype messaging.
