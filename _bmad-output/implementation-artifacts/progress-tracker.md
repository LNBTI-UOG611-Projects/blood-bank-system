# Blood Bank and Donor Management System — Progress Tracker

Last updated: 2026-12-20
Working branch: `dev/migara`

Update this file only after work has been implemented and verified. A checked item means evidence exists in the repository; it does not mean the whole feature is complete.

## Planning and Shared Foundations

- [x] Initial project specification completed.
- [x] PRD completed.
- [x] UX documents and wireframe validation completed.
- [x] Architecture document completed.
- [x] Hospital Requester implementation specification created and approved.
- [x] React dependencies installed and existing Vite frontend verified locally.
- [ ] Shared authentication, router, dashboard layout, global styles and design tokens merged into `main` and then into `dev/migara`.
- [ ] Team leader's approved shared database migration merged into `main` and then into `dev/migara`.
- [x] Personal Supabase development project configured through ignored `backend/.env`; Rails connection verified.
- [ ] Synthetic shared seed data loaded successfully.

## Hospital Requester — Frontend

### Reusable Components

- [x] `HospitalStatCard` component and role-scoped CSS implemented; frontend lint passes.
- [x] Request status badge covering all 11 approved lifecycle states; frontend lint passes.
- [x] Blood-stock summary card implemented with aggregate counts only; frontend lint passes.
- [ ] Request summary/detail component.
- [x] Loading, empty and error states implemented for the five requester views.

### Pages and Flows

- [x] Hospital Requester dashboard page shell renders locally with responsive full-width role-scoped styling.
- [x] Dashboard summary statistics, lifecycle badge and assigned-bank aggregate stock preview.
- [x] Dashboard recent-requests table renders synthetic request rows with approved lifecycle badges; frontend lint passes.
- [ ] Dashboard quick actions and final shared-layout integration.
- [ ] Dashboard synthetic fixtures replaced by scoped Rails API data.
- [x] New blood request form fields, controlled React state and positive-integer/required-field client validation implemented.
- [x] New request desktop grid corrected and visually verified; frontend lint passes.
- [x] New request assigned-bank stock context panel and mobile visual verification; frontend lint passes.
- [ ] New request Rails API submission, server errors and duplicate-submit protection.
- [x] My Requests list with synthetic rows, search, lifecycle filters and approved terminology; desktop/mobile verified.
- [x] Request details and progress view with requested, reserved, issued and remaining quantities plus lifecycle history.
- [x] Cancellation/cancellation-request confirmation interaction implemented for unallocated and partially reserved synthetic requests.
- [x] Assigned-bank Blood Stock page with component filtering, aggregate counts, freshness time and desktop/mobile verification.
- [x] Read-only Hospital Requester Profile page with no editable fields or requester mutation controls; desktop/mobile verified.
- [x] Hospital Requester request, stock and profile service modules added with centralized synthetic fixtures pending Rails integration.
- [ ] Synthetic development fixtures replaced by Rails API responses.
- [ ] Shared route and navigation integration.
- [ ] Responsive desktop/tablet/mobile behaviour verified.
- [ ] Keyboard navigation, labels, non-colour status cues and freshness times verified.
- [x] Current Hospital Requester frontend lint and production build pass.
- [x] Hospital Requester service tests pass for creation, validation/privacy, idempotency, cancellation, stock aggregation and profile context.

## Hospital Requester — Rails Backend

- [ ] `BloodRequest` and approved-schema associations added without creating migrations.
- [ ] Hospital Requester API routes and controllers added under `/api/v1`.
- [ ] Request creation service with exact schema values and validation.
- [ ] Own-hospital request list and detail queries.
- [ ] Assigned-bank aggregate stock query using only available units.
- [ ] Cancellation and cancellation-request workflow.
- [ ] Read-only requester/institution profile response.
- [ ] Server-side `hospital_requester` role and institution scoping.
- [ ] Transaction-coupled audit events for important mutations.
- [ ] Privacy response audit: no patient/donor identity, unit identifiers or screening details.
- [ ] Model, service and API request tests pass against local test PostgreSQL.

## Blood Bank Technician — Frontend (Deferred Until Hospital Requester Is Complete)

- [ ] Technician dashboard and alerts.
- [ ] Record donation screen.
- [ ] Record screening status screen.
- [ ] Register blood unit screen.
- [ ] Request queue and reserve blood units workflow.
- [ ] Initiate and confirm blood issue workflow with two different technicians.
- [ ] Record donor deferral screen.
- [ ] Discard blood unit workflow with required reason.
- [ ] Technician profile/account integration.
- [ ] Responsive, accessible states and frontend verification.

## Blood Bank Technician — Rails Backend (Deferred)

- [ ] Donation recording API.
- [ ] Append-only screening event API.
- [ ] Blood-unit registration and lifecycle API.
- [ ] Eligible request queue with High-before-Standard and FIFO ordering.
- [ ] Atomic reservation workflow and expiry handling.
- [ ] Two-technician blood-issue initiation/confirmation workflow.
- [ ] Donor deferral API using coded, non-clinical values.
- [ ] Discard workflow and auditing.
- [ ] Technician authorization, bank scoping, privacy and concurrency tests.

## Integration, Review and Deployment

- [ ] Hospital Requester frontend connected to Rails and personal Supabase development database.
- [ ] Technician frontend connected to Rails and personal Supabase development database.
- [ ] Cross-role flow verified: hospital request → technician processing → requester status update.
- [ ] Two-bank/two-hospital isolation and safety restrictions verified.
- [ ] Full lint, frontend build and Rails test suite pass.
- [ ] Code review findings resolved.
- [ ] Team leader review and merge completed.
- [ ] Deployment configuration completed without committing secrets.
- [ ] Production migration, synthetic demo data and smoke tests completed.
- [ ] Final deployed application verified.
