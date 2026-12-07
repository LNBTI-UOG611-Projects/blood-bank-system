---
title: Blood Bank and Donor Management System — Architecture
status: draft-for-review
created: 2026-12-06
updated: 2026-12-07
sources:
  - ../../prds/prd-blood-bank-management-system-2026-11-18/prd.md
  - ../../../specs/spec-blood-bank-management-system/SPEC.md
  - ../../ux-designs/ux-Blood-Bank-Management-System-2026-11-27/EXPERIENCE.md
  - ../../ux-designs/ux-Blood-Bank-Management-System-2026-11-27/DESIGN.md
---

# Architecture

> **Change log**
>
> | Date | Change | Why |
> |---|---|---|
> | 2026-12-07 | Code restarted from scratch on branch `test/stage1`; generated code archived at tag `archive/generated-code-v0` | Team rebuilds each feature from this spec, step by step |
> | 2026-12-07 | AD-1 Ruby 3.3 → **4.0**; AD-4 native Windows setup; AD-9 `schema.rb` instead of `structure.sql` | Matches the team laptops (RubyInstaller on Windows, no `pg_dump`) |
> | 2026-12-07 | §3 and §5 now describe **planned** work, not existing code | Nothing beyond the health check is implemented yet |

The PRD deliberately chose no stack. This document records the technical decisions
that let the team build the PRD consistently. The UX spine (EXPERIENCE.md) already
named React on the frontend and Ruby on Rails on the backend; this document adopts that.

## 1. Decisions

| # | Decision | Why |
|---|---|---|
| AD-1 | **Ruby on Rails 8.1 (API-only)** backend, **Ruby 4.0** (`backend/.ruby-version`) | Team constraint; strong conventions, built-in transactions/validations, Minitest |
| AD-2 | **React 19 + Vite + MUI** single-page frontend | Team constraint; MUI supplies accessible components (DESIGN.md: "inherit accessible component behavior") |
| AD-3 | **PostgreSQL hosted on Supabase** (development), connected via the session pooler | Managed PostgreSQL with no local install. Row locks (`SELECT … FOR UPDATE`), partial unique indexes, check constraints and triggers enforce safety rules in the database as well as in code. Supabase Auth/Storage/client SDK are **not** used; Rails remains the only way in |
| AD-4 | **JetBrains RubyMine on native Windows** (RubyInstaller Ruby+Devkit, Command Prompt), no WSL or Docker | Matches every team laptop. Windows-specific gems: `fiddle` (console) and `tzinfo-data`; `image_processing` removed (no uploads in scope). Setup: `docs/RUBYMINE.md` |
| AD-5 | **JSON API under `/api/v1`**, stateless JWT bearer tokens carrying a `session_version` | Logout, disable and password reset revoke every token by incrementing the version (PRD §7.1) |
| AD-6 | **Authorization in controllers + services, never in the UI** | `allow!(roles)` and `scoped!(record, institution_id)` in `ApplicationController`; cross-institution IDs return 404 and are audited (FR-03, AC-03) |
| AD-7 | **Service objects for every critical mutation** (`app/services`) | Each one wraps the state change and its `Audit.record!` in one transaction (FR-43, AC-20) |
| AD-8 | **One availability predicate** — `BloodUnit.available` | Used by stock counts, dashboards, candidate lists, reservation and issue so they always agree (PRD §5.1 rule 5) |
| AD-9 | **`db/schema.rb`** schema format (Rails default) | `structure.sql` needs PostgreSQL's `pg_dump` on every Windows laptop. Revisit if the append-only audit trigger (FR-43) is added: triggers are not captured in `schema.rb` |
| AD-10 | **Simulated SMS gateway** (`Campaigns::SimulatedGateway`) | No external integration in v1; deterministic failure path for tests |
| AD-11 | **Row level security on, with no policies, on every table** | Supabase's auto-generated Data API would otherwise expose tables to anyone with the public anon key, bypassing Rails authorization. Enforced by a test |
| AD-12 | **Tests run on a disposable local/CI PostgreSQL, never Supabase** | The suite truncates tables. Development reads `SUPABASE_DATABASE_URL` (not `DATABASE_URL`) and `test_helper.rb` refuses non-`*_test` databases |

## 2. Repository structure

This is the **target** structure. As of 2026-12-07 the backend has the Rails API skeleton, `.env`-based Supabase connection, CORS and `GET /api/v1/health`; the frontend has the Vite app, the empty folders below, `services/api.js` and a system-check page. Other entries arrive feature by feature.

```text
blood-bank-system/
├── backend/                      Rails 8.1 API
│   ├── app/controllers/api/v1/   One controller per resource; admin/ namespace
│   ├── app/models/               ActiveRecord models + HasStateMachine concern
│   ├── app/services/             Audit, Inventory::*, Requests::*, Issues::*, Campaigns::*, Camps::*
│   ├── app/serializers/view.rb   Role-appropriate JSON (hospital views omit donor/unit/screening data)
│   ├── db/migrate, schema.rb     Schema with check constraints and partial unique indexes
│   ├── db/seeds.rb               Synthetic data: 2 banks, 2 hospitals, every role
│   ├── lib/bbms/                 Error classes and shared vocabularies
│   ├── lib/tasks/bbms.rake       Expiry sweep, restore verification
│   ├── script/                   backup.sh / restore.sh (FR-44)
│   └── test/                     Minitest: models, services, integration, concurrency
├── frontend/                     React + Vite
│   └── src/
│       ├── services/             axios client + one function per API endpoint
│       ├── controllers/          hooks: useAuth, useApi, useMutation
│       ├── context/              AuthProvider
│       ├── routes/               AppRoutes (one area per role), ProtectedRoute
│       ├── layouts/              MainLayout, Sidebar (drawer on mobile), Navbar
│       ├── components/           DataTable, StatusBadge, ConfirmDialog, FormField, …
│       ├── views/<role>/         Screens per role, following the wireframe set
│       ├── theme/                MUI theme from DESIGN.md tokens
│       └── utils/                roles, navigation, vocabulary, time (Asia/Colombo)
├── .idea/runConfigurations/      Shared RubyMine run configurations
└── docs/                         BMAD.md, RUBYMINE.md, SUPABASE.md
```

## 3. How the safety rules will be enforced (planned)

> These are the **planned** enforcement points. Each row becomes real only when its feature is built and tested.

| PRD rule | Where |
|---|---|
| Unit/request/camp/offer state machines (§5) | `TRANSITIONS` tables + `HasStateMachine#transition_to!`; every change is written to `state_transitions` |
| Availability predicate (FR-16, §5.1) | `BloodUnit.available` scope; expiry boundary `expires_at > now` |
| Missing rule set fails closed (FR-16) | `Inventory::RegisterUnit` leaves `expires_at`/`rule_set` nil → unit never available |
| At most one active reservation per unit (FR-20) | Row locks in `Requests::ReserveUnits` **and** partial unique index `index_reservations_one_active_per_unit` |
| Quantity invariant (FR-26) | `HospitalRequest#assert_quantity_invariant!`, check constraints on `quantity_issued` |
| High-first, FIFO within tier (FR-28) | `HospitalRequest.queue_order` (urgency, `tier_entered_at`, id) |
| Priority override (FR-29) | `Requests::ChangePriority` — manager only, reason required, resets `tier_entered_at` |
| Two-person issue (FR-32) | `Issues::Initiate` / `Issues::Confirm`; DB check `confirmed_by_id <> initiated_by_id`; all hard checks rerun at confirm |
| Reservation expiry (FR-21) | `Requests::ExpireReservations`, run by `bin/rails bbms:sweep` (schedule every minute) |
| Patient identity excluded (FR-04) | No patient fields exist; notes/reference codes matching identifier patterns are rejected |
| Consent rechecked per attempt (FR-39) | `Campaigns::Dispatch.attempt!` reloads the donor before every attempt; unique `(campaign_id, donor_id)` |
| Audit append-only and atomic (FR-43) | `Audit.record!` inside each service transaction; PostgreSQL trigger blocks UPDATE/DELETE on `audit_events` |
| Backup/restore (FR-44) | `script/backup.sh`, `script/restore.sh` (public schema, into a scratch database) → `bin/rails bbms:verify_restore` |
| Data reachable only through Rails | Row level security on every table (Supabase Data API blocked) |

## 4. Recorded interpretations

These fill gaps in the PRD and need team/supervisor review:

1. **Request state after a reservation lapses.** PRD §5.3 lists no transition back from `Reserved`/`PartiallyReserved`
   when a reservation expires or is released. The implementation allows `Reserved → PartiallyReserved | WaitingForStock`
   and `PartiallyReserved → WaitingForStock` so the displayed state always matches the quantities.
2. **Hospital reference code.** EXPERIENCE.md gap #1 is resolved by a free-text, non-identifying `reference_code`
   validated against patient-identifier patterns.
3. **Admin password reset** issues a one-time temporary password shown once to the Admin; the existing password is never revealed.
4. **Simulated failures**: phone numbers ending in `0` fail in the simulated gateway so the Failed/retry path can be demonstrated.

## 5. Should-have scope (planned)

| Feature | Status |
|---|---|
| FR-10 Camp preregistration | Planned (duplicate and capacity checks) |
| FR-23 Donor deferrals | Planned (coded, suppresses call-ups) |
| FR-24 Unit transfers | **Deferred** — reserve an `InTransit` unit state; no transfer workflow in v1 |
| FR-35 Request notifications | **Deferred** |
| FR-40 Detailed reports / CSV / PDF exports | **Deferred** |
| FR-45 Versioned rule sets | Planned (create, activate; units keep their version) |
| FR-46 Accessibility/localisation enhancements | Planned baseline (labels, keyboard, mobile cards); no localisation |
