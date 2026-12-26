---
title: 'Sponsor end-to-end workflows'
type: 'feature'
created: '2026-12-21'
status: 'implemented'
route: 'dispatch'
context:
  - '_bmad-output/specs/spec-blood-bank-management-system/initial-project-specification.md'
  - '_bmad-output/specs/spec-blood-bank-management-system/SPEC.md'
  - '_bmad-output/planning-artifacts/prds/prd-blood-bank-management-system-2026-11-18/prd.md'
  - '_bmad-output/planning-artifacts/architecture/architecture-blood-bank-management-system-2026-12-06/ARCHITECTURE.md'
  - '_bmad-output/planning-artifacts/ux-designs/ux-Blood-Bank-Management-System-2026-11-27/EXPERIENCE.md'
  - '_bmad-output/planning-artifacts/ux-designs/ux-Blood-Bank-Management-System-2026-11-27/DESIGN.md'
---

## Intent

Implement the Sponsor role as the third allocated role on `dev/migara`, using the existing wireframes as visual direction while enforcing the final PRD and approved database schema. Sponsors can self-register as a person or organisation, maintain their own profile, browse only published camps, create and track non-monetary camp-linked offers, edit or withdraw only their own Proposed offers, and view auditable status history.

## Boundaries and Safety Rules

- Use the approved `sponsors` and `camp_sponsorships` tables and exact enum values without adding or editing migrations.
- Sponsor accounts have no institution association.
- Only active Sponsor accounts with active Sponsor profiles can access Sponsor APIs.
- Sponsor reads and writes are always scoped to the authenticated Sponsor profile.
- Only Published camps are exposed to Sponsors.
- Offers contain support type, description, non-monetary quantity/delivery detail, delivery date, camp, status, and audit history.
- No amount, price, payment, receipt, reward, banking detail, or financial-value field is accepted, stored, or returned.
- Sponsor can update or withdraw only a `proposed` offer. Accepted, Declined, Withdrawn, and Fulfilled records are read-only to the Sponsor.
- Camp Manager decisions remain outside this role implementation.
- Synthetic development data only.

## Corrected Wireframe Decisions

The visual layout was preserved, but the following wireframe elements were removed or corrected because they conflict with the final requirements or approved schema:

- `Estimated value (LKR)` and value columns were replaced with `quantity_detail`.
- `Pending`, `Confirmed`, and `Completed` labels were replaced with canonical statuses `Proposed`, `Accepted`, and `Fulfilled`.
- `Save draft` was removed because `draft` is not an approved sponsorship status.
- Donor-reach totals were replaced with Fulfilled offers and published-camp counts.
- Address and publicity-consent fields were removed because they do not exist in the approved Sponsor schema.

## Implemented API

- `POST /api/v1/auth/register/sponsor`
- `GET/PATCH /api/v1/sponsor/profile`
- `GET /api/v1/sponsor/dashboard`
- `GET /api/v1/sponsor/camps`
- `GET /api/v1/sponsor/camps/:id`
- `GET/POST /api/v1/sponsor/offers`
- `GET/PATCH /api/v1/sponsor/offers/:id`
- `POST /api/v1/sponsor/offers/:id/withdraw`

## Implemented React Screens

- Sponsor self-registration
- Sponsor dashboard
- Offer sponsorship / edit Proposed offer
- My sponsorships with filters, details, history, edit, and withdrawal
- Upcoming Published camps
- Sponsor profile

All screens use the shared authentication provider, Axios client, protected routing, and `DashboardLayout` sidebar used by the other implemented roles.

## Verification

- Sponsor integration tests: 11 runs, 61 assertions, zero failures.
- Complete Rails suite: 27 runs, 139 assertions, zero failures.
- Frontend ESLint and Vite production build pass.
- Rails Zeitwerk loading passes.
- Live personal-Supabase checks return successful login, dashboard, Published camps, own offers, and own profile responses.
- Synthetic seed account: `sponsor@bbms.test`; password is controlled by `SEED_PASSWORD` and uses the documented development default when unset.

## Deferred Team Integration

- Camp Manager acceptance, decline, fulfilment, and Accepted-to-Withdrawn transitions belong to the Camp Manager implementation.
- Final cross-role visual review and deployed-environment smoke testing remain pending.
- The approved migration remains unchanged; any new schema need must be raised with the team leader.
