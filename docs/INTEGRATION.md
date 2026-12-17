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
| `Inventory::Stock` (service) | `counts(bank_id)`: stock numbers for ANY screen (hospital requesters see only these counts) |

Models for sponsors, appointments, camp_sponsorships, donor_deferrals, sms_campaigns and sms_logs are not
made yet. The owner of that feature creates them (file name = singular table name, e.g. `sponsor.rb`).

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

## 6. When you merge dev/amanda

```
git fetch origin
git merge origin/dev/amanda
# conflict in backend/db/schema.rb → take either side, then:
cd backend
rails db:migrate
rails db:seed
```
