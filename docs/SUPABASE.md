# Database: PostgreSQL on Supabase

The Rails API stores its data in a PostgreSQL database hosted by [Supabase](https://supabase.com). Supabase is used **only as a managed PostgreSQL server** (ARCHITECTURE.md AD-3): sign-in, roles and every business rule stay in Rails. Do not use Supabase Auth, Storage or the Supabase JavaScript client. The React app talks only to the Rails API.

> Synthetic data only. Never load real donor, patient or screening data into the project.

## 1. The team project

One Supabase project, `blood-bank-system` (region South Asia, Mumbai), is shared by the whole team. The project leader created it and shares the connection string **privately** with each member. Never put it in Git, a group chat or a screenshot.

Supabase's auto-generated **Data API** should stay unused: it would let anyone with the project's public key reach tables directly, bypassing Rails authorization. Choosing **Only Connection String** under *Security options* when creating a project turns it off. Whether or not it is on, the rule in §4 keeps every table closed to it.

## 2. Connect Rails

1. In the Supabase dashboard: **Connect** (top bar) › **Direct** tab › **Type: URI** › **Method: Session pooler**.
2. Check the string contains **`pooler.supabase.com:5432`** and the username is **`postgres.<project-ref>`** (with a dot).

   | String contains | Use it? |
   |---|---|
   | `db.<ref>.supabase.co:5432` | No. Direct connection, IPv6 only, fails on most Sri Lankan networks. |
   | `pooler.supabase.com:6543` | No. Transaction pooler, no prepared statements. |
   | `pooler.supabase.com:5432` | **Yes.** Session pooler. |

3. Copy `backend\.env.example` to `backend\.env` and paste the string, replacing `[YOUR-PASSWORD]` **including the brackets**:

   ```
   SUPABASE_DATABASE_URL=postgresql://postgres.<project-ref>:<password>@aws-0-ap-south-1.pooler.supabase.com:5432/postgres
   ```

4. Test it from `backend`:

   ```cmd
   rails runner "puts ActiveRecord::Base.connection.select_value('select version()')"
   ```

   Expected: one line starting with `PostgreSQL`.

`config/database.yml` reads this variable **only in the `development` environment**. We use the name `SUPABASE_DATABASE_URL` instead of `DATABASE_URL` on purpose: Rails applies `DATABASE_URL` to every environment, including `test`.

## 3. Team rules for the shared database

1. **One person runs migrations on Supabase**, and only after the migration is merged into `main`. Everyone else pulls `main`, and their `db/schema.rb` updates.
2. **Never** run `rails db:drop`, `db:reset`, `db:rollback` or the test suite against Supabase.
3. **Never edit a migration after it has run** on Supabase. Write a new migration instead.
4. **Never create or change tables in the Supabase dashboard.** Rails migrations own the schema; otherwise `db/schema.rb` stops matching the database.
5. Don't edit rows by hand in the Table Editor. Use the app or `db/seeds.rb`.

## 4. Row level security for new tables

ARCHITECTURE.md AD-11: every table gets row level security switched on, with no policies, as a second safety layer in case the Data API is ever re-enabled. Rails connects as the table owner and is not affected. Add this to each migration that creates a table:

```ruby
execute "ALTER TABLE my_new_table ENABLE ROW LEVEL SECURITY"
```

## 5. Tests never use Supabase

Running the test suite empties the test database, so tests use a separate, disposable PostgreSQL database (`backend_test` in `config/database.yml`), never Supabase (ARCHITECTURE.md AD-12). Setting up a local PostgreSQL for tests on Windows is planned for when the first tests are written.

## 6. Schema file

We use Rails' default `db/schema.rb` (ARCHITECTURE.md AD-9). Commit it whenever a migration changes it.
