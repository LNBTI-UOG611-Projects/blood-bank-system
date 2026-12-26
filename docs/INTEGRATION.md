# Integration rules (read before you add a table, model or status)

We will join every branch into ONE database. These rules make that a normal `git merge` + `rails db:migrate`,
with no renaming afterwards.

## 1. All tables already exist (schema v1)

`backend/db/migrate/20261217100000_create_shared_schema_v1.rb` creates every table from the
**BBDMS Database Schema v1** PDF, with the exact names, columns, CHECKs, unique indexes and row level security.

| Already created by | Tables |
|---|---|
| Amanda (earlier) | institutions, users, audit_events, hospital_bank_links |
| Nayanajith (same files on every branch) | blood_camps `20261213160000`, donors `20261214000000` |
| Shared schema v1 | rule_sets, sponsors, donor_deferrals, appointments, camp_sponsorships, donations, blood_units, screening_events, blood_requests, reservations, blood_issues, sms_campaigns, sms_logs |

- **Never** write `create_table` for one of these tables again.
- Need a change? Add a NEW migration in your branch (`add_column …`) and tell the team.
- Never edit a migration that is already on GitHub.

## 2. Shared models: add to them, don't create your own

These model files exist. Add your methods to them; never make a second model for the same table.

| Model | Shared rule inside it (use it, don't rewrite it) |
|---|---|
| `BloodUnit` | `BloodUnit.available`: the ONE availability rule (AD-8). Also `expiring_within(days)` and `fefo` |
| `BloodRequest` | `queue_order`, `in_queue`, `quantity_remaining`, `allocation_status` (the status after a reserve, release or issue) |
| `Reservation`, `BloodIssue`, `Donation`, `ScreeningEvent` | Associations, validations that match the database CHECKs |
| `RuleSet` | `RuleSet.current!` (fails closed), `expiry_days_for`, `low_stock_for`, `reservation_minutes` |
| `BloodTypes` | `GROUPS`, `COMPONENTS` |
| `DonorDeferral` | `CATEGORY_CODES`, `active_on(date)` scope, `active?`. Technicians record deferrals (FR-23); the Medical Officer only reads them |
| `SmsCampaign` | `TYPES` (`camp_notice`, `call_up`), `STATUSES`, `MAX_LENGTH` (320), the word check that keeps screening/diagnosis words out of messages (FR-39), `label` |
| `SmsLog` | ONE row per campaign + donor (unique index). `STATUSES` (`queued` → `delivered` / `failed` / `suppressed` → `replied`), `RESPONSES` (`accepted`, `declined`) |
| `Inventory::Stock` (service) | `counts(bank_id)`: stock numbers for ANY screen (hospital requesters see only these counts) |

Models for sponsors, appointments and camp_sponsorships are not made yet. The owner of that feature creates
them (file name = singular table name, e.g. `sponsor.rb`).

## 3. Exact values, never typed by hand

- Backend: the constants in the models (`BloodRequest::STATUSES`, `BloodUnit::STATUSES` …).
- Frontend: `src/utils/schema.js` (same strings) and `<StatusBadge kind="request" value={r.status} />`.
- API JSON keys are the column names (snake_case). Services turn them into camelCase for React.

## 4. Services: one folder per area

`app/services/requests/…` (`Requests::ChangePriority`), `app/services/inventory/…`, `app/services/issues/…`
(ARCHITECTURE.md). Every change + its `Audit.record!` sit in ONE transaction.

## 5. Demo data

`rails demo:seed` fills the real tables with synthetic rows (codes start with `DEMO-`, donors are
"Demo donor NN"). `rails demo:clear` removes only those rows. Screens read the real tables, so when real
features write real rows, **no code changes**.

## 6. SMS: simulated only (FR-38)

Every SMS goes through `Sms::SimulatedGateway.deliver(phone:, body:, attempt:)`. Nothing leaves the server and
"delivered" means *simulated* delivered. Same input, same answer: a phone ending in 9 fails on its first attempt
and is delivered on a retry, so demos and tests always behave the same.

**Medical Officer call-ups** (`/api/v1/medical_officer/…`, role `medical_officer`, own blood bank only):

| Method + path | What it does |
|---|---|
| `GET candidates?blood_group&district&last_before&page&per_page` | Donors to review (active, SMS consent, not opted out or paused, no active deferral, last donation before the rule-set cutoff). Masked phones only. 422 without an active rule set |
| `GET campaigns?page&per_page` | Call-ups of this bank, newest first, with message counts |
| `GET campaigns/:id?status&page&per_page` | One call-up and its recipients |
| `POST campaigns` `{blood_group, district, last_before, donor_ids, message}` | Makes a DRAFT. The server checks every donor again; one `queued` log each; `skipped` = no longer candidates |
| `POST campaigns/:id/deliver` | Approves (the caller is the approver) and sends the queued messages |
| `POST campaigns/:id/retry_failed` | Sends the FAILED messages again, on the same log (attempts + 1) |
| `POST campaigns/:id/cancel` `{reason}` | Drafts only; the reason goes in the audit log |
| `POST campaigns/:id/reply` `{log_id, response}` | Saves the donor's answer on a delivered message |

Services: `Campaigns::Candidates`, `Campaigns::Create`, `Campaigns::Send`, `Campaigns::RecordReply`,
`Campaigns::Cancel`. Consent is checked again on every attempt: a donor who opted out, was paused or deferred
since the list was made becomes `suppressed`, not sent.

**Camp notices (camp manager)** use the same tables: `SmsCampaign` with `campaign_type: "camp_notice"` and a
`camp_id` (no blood group, no rule set), sent through the same gateway. **A donor's reply** to any SMS sets
`sms_logs.status = "replied"` and `response` (`accepted` / `declined`).

## 7. Lists and filters on screens

- Lists accept `?per_page=` (1–100; anything else keeps the list's default). Screens send
  `PAGE_SIZE` (10) from `src/utils/schema.js` and show `<Pagination>` with page numbers.
- Filters: `<FilterPanel search={…} active={n} onClear={…}>` keeps the main search visible and folds the
  other filters behind a "Filters" button (phone and desktop).

## 8. Getting `main` into your branch

`main` has the landing, login and register pages (PR #11) with a cut-down `schema.rb`, `seeds.rb` and
`routes.rb`. The full versions, all 9 migrations and the shared models are on `dev/amanda` until the next
approved merge.

```
git checkout dev/<your-name>
git fetch origin
git merge --no-commit --no-ff origin/main   # preview: see the conflicts first
git status
```

- Shared auth files (App.jsx, AuthProvider, ProtectedRoute, api.js, auth.service.js, LoginPage, sessions /
  application controllers, User, Institution, AuditEvent, Audit): keep **main's** version.
- `schema.rb`, `seeds.rb`, migrations and shared models: take **dev/amanda's** version
  (`git checkout origin/dev/amanda -- <file>`), never main's cut-down copy.
- `routes.rb` and `routes/AppRoutes.jsx`: keep main's part and add your own routes below it.
- Then `git add -A`, commit, `npm run test:api`, push. Unsure about a conflict? Ask before committing.
