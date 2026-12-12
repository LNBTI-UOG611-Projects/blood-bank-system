# Testing (Minitest, Rails' built-in framework)

## One-time setup
1. Install PostgreSQL for Windows (local, only for tests). Remember the password you choose for the `postgres` user.
2. Add this line to `backend\.env` (replace the password):
   ```
   TEST_DATABASE_URL=postgresql://postgres:YOUR_LOCAL_PASSWORD@localhost:5432/backend_test
   ```
   Tests NEVER use Supabase: `test/test_helper.rb` stops if the database is not a local `*_test` one (AD-12).

## Run all tests (from the project root)
```
npm run test:api
```
This creates the local `backend_test` database if needed, applies every migration, then runs `rails test`.
(`SCHEMA=tmp/no_schema_use_migrations.rb` tells Rails NOT to load db/schema.rb: that file comes from Supabase
and lists Supabase-only extensions such as `supabase_vault`, which a local PostgreSQL does not have.)

Something half-built after an error? Start the test database again: `cd backend` → `rails db:drop RAILS_ENV=test` → `cd ..` → `npm run test:api`.
Only run one file: `cd backend` → `rails test test/integration/admin_users_test.rb`
Only one test: add the line number, e.g. `rails test test/integration/admin_users_test.rb:42`

## Where tests go
| Folder | What it tests | Example |
|---|---|---|
| `test/models/` | Rules inside one model | "a technician must belong to a blood bank" |
| `test/integration/` | The API: status codes, JSON, who is allowed | "donor → /admin/users gives 403" |
| `test/fixtures/*.yml` | Synthetic test data loaded before every test | `users(:technician)`, `institutions(:colombo_bank)` |

Helpers (in `test/test_helper.rb`): `auth(users(:admin))` gives login headers, `json` is the response body,
`last_audit` is the newest audit row. Every test runs inside a transaction that is rolled back, so tests never affect each other.

## Rules for the team
- Every new API endpoint gets an integration test: success, 401 (not logged in), 403 (wrong role), 422 (bad input).
- Every business rule gets a model test.
- Synthetic data only in fixtures. Each member adds fixtures for their own tables (e.g. `test/fixtures/donations.yml`).
- After you add a migration, `npm run test:api` migrates the test database for you.
