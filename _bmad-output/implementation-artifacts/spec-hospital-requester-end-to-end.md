---
title: 'Hospital Requester end-to-end workflows'
type: 'feature'
created: '2026-12-09'
status: 'ready-for-review'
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

**Approach:** Build the five Hospital Requester screens in React and the matching Rails `/api/v1` resources, preserving the wireframes' visual direction while correcting their unsafe or obsolete details. Use the team leader's approved shared migration unchanged on `dev/migara`, apply it to the developer's personal Supabase database, and implement and verify the Hospital Requester backend on this branch before later team-database integration.

## Boundaries & Constraints

**Always:** Use the PDF's exact `blood_requests`, `hospital_bank_links`, `blood_units`, institutions, and users column/value names and use the approved shared migration without editing it. Scope every response to `current_user.institution_id`; expose only assigned-bank aggregate stock and the requester's hospital requests. Use `high`/`standard`, positive integer quantities, optional non-identifying `reference_code`, all 11 approved request states, remaining quantity, freshness times, accessible labels, responsive layouts, synthetic data, and Rails-side authorization/auditing. Reuse the team's compatible authentication conventions and later integrate its shared router, `DashboardLayout`, design tokens, global styles, providers, and API client; keep role-owned code in predictable `views/hospitalRequester`, `components/hospitalRequester`, and `services` paths. Teach the React → Rails → PostgreSQL data flow as each layer is implemented.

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
- `backend/app/models/` and `backend/app/services/` -- add associations, validation, aggregate stock query, request creation/cancellation, and audit transactions using the approved schema unchanged on this branch.
- `backend/test/` -- add model/service/request tests using local PostgreSQL only, never Supabase.
- `docs/SUPABASE.md` -- operational contract only; do not change or bypass it.

## Tasks & Acceptance

**Execution:**
- [x] Shared frontend integration -- role-aware authentication, protected routes, Axios client and responsive `DashboardLayout` are integrated on `dev/migara`; team review/merge to `main` remains external.
- [x] `frontend/src/views/hospitalRequester/`, `frontend/src/components/hospitalRequester/`, and `frontend/src/services/` -- all five corrected wireframe flows are implemented against Rails, with fixtures limited to tests/explicit fixture mode.
- [x] `backend/app/models/`, `services/`, `controllers/api/v1/`, `config/routes.rb` -- scoped requests, assigned-bank stock, read-only profile, safe cancellation and transaction-coupled audit writes use the approved migration unchanged.
- [x] `backend/test/` and frontend checks -- two-bank/two-hospital isolation, validation, idempotency, cancellation, history, privacy and assigned-bank behavior are covered.

**Acceptance Criteria:**
- Given a Hospital Requester on desktop or mobile, when they navigate the role area, then all five pages match the established visual direction and remain keyboard/touch operable.
- Given two hospitals and two banks, when requester A queries by list, detail, search, dashboard, stock, or direct ID, then no data belonging outside A's hospital/assigned bank is returned.
- Given a valid submission, when it succeeds, then the UI shows the persisted request and exact approved lifecycle/count fields without claiming approval or availability guarantees.
- Given any Hospital Requester response, when inspected, then it contains no patient/donor identity, unit identifier, screening detail, or clinical compatibility claim.

## Implementation Notes

- 2026-12-20: The user clarified the team leader's instruction: implement the role backend on `dev/migara` against a personal Supabase project using the approved `20261217100000_create_shared_schema_v1.rb` migration unchanged; a combined team database comes later.
- 2026-12-20: Added frontend request, stock, and profile service boundaries backed by centralized synthetic fixtures. All five requester views now expose loading/error/empty behavior, and the temporary preview navigation supports dashboard quick actions and redirects a successful request to My Requests.
- 2026-12-20 verification: `npm run lint`, `npm test`, `npm run build`, and `git diff --check` pass. Four service tests cover valid creation, field/privacy validation, idempotent submission, cancellation state changes, aggregate stock privacy, and read-only profile context.
- 2026-12-20 backend: added token authentication, active-user/institution checks, hospital-scoped request list/detail/create/cancel endpoints, assigned-bank aggregate stock, read-only profile, model validations, same-transaction append-only audit writes, idempotency protection, synthetic seeds, and model/integration tests. Live API checks against the personal Supabase database verified 401 unauthenticated, 403 wrong role, 404 cross-hospital access, 422 patient-like reference validation, request creation/idempotency/cancellation, stock aggregation, and profile responses.
- 2026-12-20 backend verification: installed local PostgreSQL 17, created the isolated `backend_test` database, and applied the approved migrations directly because the Supabase-generated `schema.rb` lists provider-only extensions. `bundle exec rails test` passes with 9 runs and 41 assertions; `bundle exec rails zeitwerk:check` passes; `bundle exec rubocop app test config/routes.rb db/seeds.rb` reports no offenses. The test helper now aborts unless the database is a local `*_test` database and not a Supabase host.
- 2026-12-20 compatibility review: the shared frontend authentication/layout and shared Rails foundation already exist on `origin/dev/amanda` and `origin/dev/nayanajith` but are not in `main`. Requester inventory code was aligned with the shared `Inventory::Stock.counts(bank_id)` contract. Do not copy those role/shared branches into this branch; merge the approved shared foundation from `main` when the team leader publishes it, then resolve only the requester-specific integration points.
- Shared-layout/login integration is complete on `dev/migara`. Browser services call Rails by default, while frontend tests and explicit `VITE_USE_FIXTURES=true` mode use synthetic fixtures. The approved migration remains unchanged.
- 2026-12-21 final requester audit: compared the implementation with the final specification, PRD, architecture, DESIGN/EXPERIENCE documents, all five Hospital Requester wireframes and the approved schema. Removed the hard-coded bank, added multiple assigned-bank handling, future-needed-by validation, Rails error mapping, canonical lifecycle history, cancellation reasons, partial-issue cancellation review, truthful profile fields, corrected routes, responsive records and responsive role navigation.
- 2026-12-21 verification: targeted requester tests pass (`12 runs, 54 assertions`), the full Rails suite passes (`30 runs, 152 assertions`), frontend service tests pass (`5/5`), ESLint and the production Vite build pass, and a live synthetic Supabase smoke flow completed login → profile → stock → create → cancel with lifecycle `submitted,cancelled`. Populated desktop views for all five pages and the mobile My Requests view were visually checked.
- The original frozen matrix says issued requests are rejected for cancellation. The final PRD lifecycle is authoritative: a non-terminal partially issued request may enter `cancellation_requested`; issued quantities remain immutable and staff must close it safely. The implementation and tests follow that final rule without inventing a clinical policy.

## Spec Change Log

## Review Triage Log

## Verification

**Commands:**
- `cd frontend && npm run lint && npm run build` -- expected: no lint/build errors.
- `cd backend && bin/rails test` -- expected: requester model/service/request tests pass against local test PostgreSQL.
- `git diff --check` -- expected: no whitespace errors.

**Manual checks (if no CLI):**
- Compare all five pages with wireframes at desktop and narrow widths; confirm corrected labels, read-only profile, assigned-bank-only stock, full request states/counts, and synthetic/prototype messaging.
