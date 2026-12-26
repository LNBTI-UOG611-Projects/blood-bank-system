# Project Progress, Demo and Next-Step Guide

Last updated: 2026-12-21
Branch: `dev/migara`

## Current result

The Hospital Requester role is implemented end to end and ready for team review. Its five React screens use the Rails API and the developer's personal Supabase PostgreSQL database. Authorization, hospital/bank scope, privacy restrictions, lifecycle rules, audit events and synthetic-data rules are enforced in Rails rather than only hidden in the UI.

The Blood Bank Technician and Sponsor role implementations are also present on this branch. Deployment and merging to the team branch are not complete.

## Work completed from the beginning

1. Reviewed the original proposal and treated its old use-case/class diagrams as superseded.
2. Created the initial project specification and BMAD `SPEC.md` around the updated eight-role use-case model.
3. Moved the BMAD installation and generated artifacts into the cloned project repository and continued only on `dev/migara`.
4. Generated and validated the BMAD PRD while preserving the confirmed scope, rules, safety restrictions and eight roles.
5. Imported and reviewed the team's Figma wireframes, then generated UX DESIGN/EXPERIENCE artifacts and a validation report.
6. Created the BMAD architecture and implementation planning artifacts.
7. Rebuilt the project foundation as a Rails API plus React/Vite frontend with PostgreSQL, protected routes, authentication, API client, shared role layout and health checks.
8. Configured a private personal Supabase project through ignored `backend/.env`, applied the approved shared migrations unchanged and loaded synthetic seeds.
9. Implemented Hospital Requester frontend pages: dashboard, new blood request, request tracking/details, assigned-bank stock and read-only profile.
10. Implemented Hospital Requester backend: scoped list/detail/create/cancel/profile/stock APIs, validation, idempotency, privacy filtering, lifecycle history, cancellation rules and same-transaction audit events.
11. Implemented Blood Bank Technician frontend/backend workflows: dashboard, donation/pre-check, screening, blood units, reservation, two-technician issue, deferral and discard.
12. Implemented Sponsor frontend/backend workflows: registration/profile, published camps, non-payment sponsorship offers, own-offer lifecycle/history and dashboard.
13. Re-audited Hospital Requester against the final BMAD specification, PRD, architecture, UX documents, all five wireframes and approved database schema.
14. Corrected the remaining requester gaps: real assigned-bank selection, multiple bank support, correct routes, API field-error mapping, future deadlines, true lifecycle history, required cancellation reason, partially issued cancellation review, truthful profile fields, mobile record cards and responsive navigation.
15. Added and ran automated tests, production builds, live API smoke tests and populated desktop/mobile visual checks.

## How to run the project for a demonstration

Open two terminals from the repository root.

Terminal 1:

```bash
cd backend
bundle exec rails server
```

Terminal 2:

```bash
cd frontend
npm run dev
```

Open `http://localhost:5173/login` and sign in with the synthetic requester account created by `db:seed`. Do not use or demonstrate real personal or patient data.

## Hospital Requester demo order

1. **Dashboard:** explain the open/fulfilled/waiting totals, recent requests, assigned-bank stock preview and quick actions.
2. **New request:** select the assigned bank, enter only a non-identifying reference, choose High/Standard urgency and submit a positive whole-unit quantity with a future needed-by time.
3. **My requests:** search/filter, open a request, explain requested/reserved/issued/remaining quantities and the lifecycle history.
4. **Cancellation:** explain immediate cancellation before allocation and staff-reviewed `cancellation_requested` after allocation or partial issue. A reason is required; already issued quantities are never erased.
5. **Blood stock:** show aggregate assigned-bank counts and freshness time. Explain that the page does not reserve units, expose unit/donor details or claim compatibility.
6. **Profile:** show that hospital/account data and all assigned banks are read-only and administrator-managed.

## Verification commands

From `frontend`:

```bash
npm run lint
npm test
npm run build
```

From `backend`:

```bash
bundle exec rails zeitwerk:check
bundle exec rails test
bundle exec rails db:migrate:status
```

From the repository root:

```bash
git diff --check
git status
git log --oneline --decorate -20
```

Expected verified results on 2026-12-21:

- Frontend service tests: 5 passed.
- Frontend lint: passed.
- Frontend production build: passed.
- Targeted Hospital Requester Rails tests: 12 runs, 54 assertions, no failures.
- Full Rails tests: 30 runs, 152 assertions, no failures.
- Rails eager loading: passed.
- Live synthetic requester smoke flow: login, profile, stock, create and cancel passed.

## Before pushing

1. Confirm `git status` is clean after the documentation commit.
2. Confirm no `.env`, credentials, `master.key`, real personal data, `node_modules`, logs or temporary screenshots are tracked.
3. Review the new commits with `git log --oneline origin/dev/migara..HEAD`.
4. Push only the current branch:

```bash
git push origin dev/migara
```

5. Update the existing pull request if it is still open. If the earlier pull request was merged or closed, create a new pull request from `dev/migara` to the team-approved target branch.

## What to do next

1. Ask the team leader to review the Hospital Requester, Technician and Sponsor commits and confirm the merge target.
2. Resolve review feedback without changing the approved shared schema independently.
3. Run a team integration test after other members' roles are merged, especially Hospital Requester → Technician reservation/issue → Requester status update.
4. Re-run migrations and seeds against the team-approved integration database using only synthetic data.
5. Complete deployment configuration through environment variables, run production migrations and smoke tests, then update the tracker only after deployment is genuinely verified.

## Not yet complete

- Team-leader code review and merge.
- Cross-branch integration with all group members' roles.
- Shared/team database integration.
- Production deployment and final deployed smoke test.
