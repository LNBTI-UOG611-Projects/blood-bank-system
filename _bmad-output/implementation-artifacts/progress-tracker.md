# Blood Bank and Donor Management System — Progress Tracker

Last updated: 2026-12-21
Working branch: `dev/migara`

Update this file only after work has been implemented and verified. A checked item means evidence exists in the repository; it does not mean the whole feature is complete.

## Planning and Shared Foundations

- [x] Initial project specification completed.
- [x] PRD completed.
- [x] UX documents and wireframe validation completed.
- [x] Architecture document completed.
- [x] Hospital Requester implementation specification created and approved.
- [x] React dependencies installed and existing Vite frontend verified locally.
- [x] Shared authentication, protected router, API client and responsive dashboard layout integrated on `dev/migara` (team leader declined a shared-foundation merge to `main`; final merge remains a team review action).
- [ ] Team leader's approved shared database migration merged into `main` and then into `dev/migara`.
- [x] Personal Supabase development project configured through ignored `backend/.env`; Rails connection verified.
- [x] Synthetic shared seed data loaded successfully in the personal Supabase development database.

## Hospital Requester — Frontend

### Reusable Components

- [x] `HospitalStatCard` component and role-scoped CSS implemented; frontend lint passes.
- [x] Request status badge covering all 11 approved lifecycle states; frontend lint passes.
- [x] Blood-stock summary card implemented with aggregate counts only; frontend lint passes.
- [x] Request summary/detail view with lifecycle history and quantity progress.
- [x] Loading, empty and error states implemented for the five requester views.

### Pages and Flows

- [x] Hospital Requester dashboard page shell renders locally with responsive full-width role-scoped styling.
- [x] Dashboard summary statistics, lifecycle badge and assigned-bank aggregate stock preview.
- [x] Dashboard recent-requests table renders synthetic request rows with approved lifecycle badges; frontend lint passes.
- [x] Dashboard quick actions and shared-layout integration.
- [x] Dashboard service uses scoped Rails API data in the browser; fixtures remain only for automated frontend tests and explicit fixture mode.
- [x] New blood request form fields, controlled React state and positive-integer/required-field client validation implemented.
- [x] New request desktop grid corrected and visually verified; frontend lint passes.
- [x] New request assigned-bank stock context panel and mobile visual verification; frontend lint passes.
- [x] New request Rails API submission, server errors and duplicate-submit protection.
- [x] My Requests list with synthetic rows, search, lifecycle filters and approved terminology; desktop/mobile verified.
- [x] Request details and progress view with requested, reserved, issued and remaining quantities plus lifecycle history.
- [x] Cancellation interaction requires a reason; unallocated requests cancel immediately while allocated or partially issued requests enter `cancellation_requested` without losing issued counts.
- [x] Assigned-bank Blood Stock page with component filtering, aggregate counts, freshness time and desktop/mobile verification.
- [x] Read-only Hospital Requester Profile page with no editable fields or requester mutation controls; desktop/mobile verified.
- [x] Hospital Requester request, stock and profile services integrated with Rails; fixtures are limited to tests and explicit fixture mode.
- [x] Browser services use Rails API responses; synthetic fixtures remain isolated to tests/explicit fixture mode.
- [x] Shared protected routes and role navigation integration.
- [x] Responsive desktop and mobile behaviour visually verified in a populated headless-Chrome pass; requester tables become mobile cards and navigation becomes a drawer.
- [x] Native labels, focus styles, non-colour status text, minimum touch targets and Asia/Colombo freshness times implemented and reviewed.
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
- [x] Targeted Hospital Requester model/API tests pass (`12 runs, 54 assertions`); full Rails suite passes (`30 runs, 152 assertions`).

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

## Sponsor — Frontend

- [x] Sponsor self-registration for person and organisation profiles.
- [x] Sponsor dashboard with own scoped offer counts and upcoming supported camps.
- [x] Published upcoming-camps browser with district filtering and offer action.
- [x] Non-payment sponsorship form using approved support types, quantity/delivery detail, and delivery date.
- [x] My Sponsorships list with canonical status filters and own-offer isolation.
- [x] Proposed-offer edit and withdrawal interactions.
- [x] Offer detail and auditable status-history display.
- [x] Own Sponsor profile view/update without unsupported address or payment fields.
- [x] Shared protected routes, Axios client, authentication context, and sidebar navigation integration.
- [x] Wireframe conflicts corrected: no financial value, draft offer, donor-reach total, unsupported address, or obsolete status labels.
- [x] Frontend lint and production build pass.
- [ ] Final visual verification in Safari at desktop, tablet, and mobile widths.

## Sponsor — Rails Backend

- [x] `Sponsor` and `CampSponsorship` domain models use the approved shared schema without a new migration.
- [x] Audited Sponsor self-registration and own-profile update APIs.
- [x] Server-side Sponsor role and active-profile authorization.
- [x] Published-camp-only catalogue; Draft/Pending/Completed/Cancelled camps are not exposed.
- [x] Own-offer list/detail scope blocks cross-Sponsor direct-ID access.
- [x] Audited create/update/withdraw services with same-transaction audit writes.
- [x] Sponsor edit/withdraw restricted to Proposed offers; terminal and accepted records are protected.
- [x] No payment amount/value fields are permitted, stored, or returned.
- [x] Sponsor dashboard derives totals only from the authenticated Sponsor's records.
- [x] Synthetic Sponsor account, three Published camps, and demonstration offers seeded in personal Supabase.
- [x] Sponsor integration tests pass (`11 runs, 61 assertions`).

## Integration, Review and Deployment

- [x] Hospital Requester frontend connected to Rails and personal Supabase development database.
- [x] Technician frontend connected to Rails and personal Supabase development database.
- [x] Sponsor frontend connected to Rails and personal Supabase development database.
- [ ] Cross-role flow verified: hospital request → technician processing → requester status update.
- [x] Two-bank/two-hospital isolation and key safety restrictions verified in integration tests.
- [x] Current `dev/migara` frontend lint/build, complete Rails tests, targeted role style, and Rails loading checks pass. Full RuboCop still reports pre-existing formatting warnings in approved migration files, which were intentionally not edited.
- [x] Hospital Requester BMAD/PRD/wireframe audit findings resolved on `dev/migara`.
- [ ] Team leader review and merge completed.
- [ ] Deployment configuration completed without committing secrets.
- [ ] Production migration, synthetic demo data and smoke tests completed.
- [ ] Final deployed application verified.
