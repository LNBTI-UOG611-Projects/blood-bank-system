---
title: 'Blood Bank Technician end-to-end workflows'
type: 'feature'
created: '2026-12-20'
status: 'implemented-pending-visual-review'
route: 'dispatch'
---

## Intent

Implement Migara's Blood Bank Technician allocation using the approved schema, PRD and existing wireframes. The role records synthetic donations, units, supplied screening states, coded deferrals, reservations, discards and two-person confirmed issues. It does not make clinical decisions.

## Role Screens

1. Technician dashboard — scoped stock, pending-screening, expiry, request and issue-confirmation summaries.
2. Pre-check and donation — record supplied synthetic values and optionally create a pending-screening unit.
3. Blood units — register, filter, screen and discard bank-scoped units.
4. Issue units — view ordered requests, inspect exact-match FEFO candidates, reserve, initiate and confirm.
5. Deferrals — view history and record restricted category codes without narrative clinical policy.

## Safety Contract

- Use the approved migration and exact column/state names without adding tables or columns.
- Every endpoint requires an active `technician` account attached to the same active blood bank.
- Availability is only Passed + Available + unexpired.
- Candidate display is exact request group/component and FEFO ordering; it is not a compatibility decision.
- Reservations are atomic, last 30 synthetic minutes and cannot exceed request remainder.
- Issue requires an active current reservation and two distinct same-bank technician accounts.
- Issued, discarded and expired units are terminal. Screening corrections append history.
- Important mutations and denied access are audited in the same transaction.
- Synthetic data only; no real donor, patient, screening or clinical-policy data.

## Implementation Map

- `backend/app/controllers/api/v1/technician/` — role-scoped HTTP endpoints.
- `backend/app/services/technician_donations/`, `inventory/`, `requests/`, `reservations/`, `issues/`, `deferrals/` — transactional business operations.
- `backend/test/integration/technician_api_test.rb` — authorization, bank scope, lifecycle and two-person issue verification.
- `frontend/src/views/technician/` — five role screens.
- `frontend/src/services/technician.service.js` — React-to-Rails API boundary.
- `frontend/src/layouts/DashboardLayout.jsx` and authentication context — standard role-aware shell used by both allocated roles.

## Verification

- Rails suite: 16 runs, 78 assertions, zero failures before final documentation update.
- Technician live API: login and all seven role data endpoints returned HTTP 200 against personal Supabase.
- Frontend: ESLint and Vite production build pass before final documentation update.
- Remaining: visual browser review at desktop/mobile widths and complete manual two-account browser demonstration.
