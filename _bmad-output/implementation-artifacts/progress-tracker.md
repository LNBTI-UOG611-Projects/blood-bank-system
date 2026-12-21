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
- [x] Synthetic shared seed data loaded successfully in the personal Supabase development database.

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
- [x] Dashboard service uses scoped Rails API data in the browser; fixtures remain only for automated frontend tests and explicit fixture mode.
- [x] New blood request form fields, controlled React state and positive-integer/required-field client validation implemented.
- [x] New request desktop grid corrected and visually verified; frontend lint passes.
- [x] New request assigned-bank stock context panel and mobile visual verification; frontend lint passes.
- [x] New request Rails API submission, server errors and duplicate-submit protection.
- [x] My Requests list with synthetic rows, search, lifecycle filters and approved terminology; desktop/mobile verified.
- [x] Request details and progress view with requested, reserved, issued and remaining quantities plus lifecycle history.
- [x] Cancellation/cancellation-request confirmation interaction implemented for unallocated and partially reserved synthetic requests.
- [x] Assigned-bank Blood Stock page with component filtering, aggregate counts, freshness time and desktop/mobile verification.
- [x] Read-only Hospital Requester Profile page with no editable fields or requester mutation controls; desktop/mobile verified.
- [x] Hospital Requester request, stock and profile service modules added with centralized synthetic fixtures pending Rails integration.
- [x] Browser services use Rails API responses; synthetic fixtures remain isolated to tests/explicit fixture mode.
- [ ] Shared route and navigation integration.
- [ ] Responsive desktop/tablet/mobile behaviour verified.
- [ ] Keyboard navigation, labels, non-colour status cues and freshness times verified.
- [x] Current Hospital Requester frontend lint and production build pass.
- [x] Hospital Requester service tests pass for creation, validation/privacy, idempotency, cancellation, stock aggregation and profile context.

## Hospital Requester — Rails Backend

- [x] `BloodRequest` and approved-schema associations added without creating a competing migration.
- [x] Hospital Requester API routes and controllers added under `/api/v1`.
- [x] Request creation service with exact schema values and server-side validation.
- [x] Own-hospital request list and detail queries.
- [x] Assigned-bank aggregate stock query using only available, passed and unexpired units.
- [x] Cancellation and cancellation-request workflow.
- [x] Read-only requester/institution profile response.
- [x] Server-side `hospital_requester` role, active-institution checks and hospital scoping.
- [x] Transaction-coupled append-only audit events for request mutations and authentication events.
- [x] Privacy response audit: no patient/donor identity, unit identifiers or screening details; patient-like references/notes are rejected.
- [x] Model and API integration tests pass against isolated local PostgreSQL (`9 runs, 41 assertions`).

## Blood Bank Technician — Frontend

- [x] Technician dashboard and operational summaries.
- [x] Pre-check and synthetic donation recording screen.
- [x] Record supplied screening status interaction.
- [x] Register blood unit interaction linked to a donation and active rule set.
- [x] High/Standard request queue, exact-match FEFO candidates and reserve workflow.
- [x] Initiate and separately confirm blood issue workflow; server requires two different technicians.
- [x] Record coded donor deferral screen.
- [x] Discard blood unit workflow with required reason.
- [x] Role-aware login, account display, logout and standard sidebar navigation for both allocated roles.
- [ ] Responsive, accessible states and frontend verification.

## Blood Bank Technician — Rails Backend

- [x] Donation recording API with atomic optional unit creation.
- [x] Append-only screening event API with failed/pending availability guards.
- [x] Blood-unit registration and guarded lifecycle API.
- [x] Request queue with High-before-Standard and FIFO ordering.
- [x] Atomic reservation workflow, unique active reservation guard and 30-minute expiry handling.
- [x] Two-technician blood-issue initiation/confirmation workflow with final state rechecks.
- [x] Donor deferral API using restricted coded, non-clinical values.
- [x] Terminal discard workflow with required reason and auditing.
- [x] Technician authorization, bank scoping, privacy and operational integration tests.

## Integration, Review and Deployment

- [ ] Hospital Requester frontend connected to Rails and personal Supabase development database.
- [ ] Technician frontend connected to Rails and personal Supabase development database.
- [ ] Cross-role flow verified: hospital request → technician processing → requester status update.
- [x] Two-bank/two-hospital isolation and key safety restrictions verified in integration tests.
- [x] Current `dev/migara` frontend lint/tests/build and Rails tests/style/loading checks pass.
- [ ] Code review findings resolved.
- [ ] Team leader review and merge completed.
- [ ] Deployment configuration completed without committing secrets.
- [ ] Production migration, synthetic demo data and smoke tests completed.
- [ ] Final deployed application verified.
