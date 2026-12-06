# Database: PostgreSQL on Supabase

The Rails API stores its data in a PostgreSQL database hosted by
[Supabase](https://supabase.com). Supabase is used **only as a managed PostgreSQL server**:
sign-in, roles and every business rule stay in Rails. Do not use Supabase Auth,
Storage, or the Supabase JavaScript client from the React app — the frontend talks
only to the Rails API.

> Synthetic data only. Never load real donor, patient or screening data into the project.

## 1. Create the project (once, by one team member)

1. Create a Supabase project. Note the **database password** you choose.
2. Share access with teammates via **Organization → Team** in the Supabase dashboard,
   or share the connection string privately (never in Git, chat logs or screenshots).

## 2. Connect Rails

1. In Supabase: **Connect** (top bar) or **Project Settings → Database → Connection string**.
2. Choose **Session pooler** (port `5432`). It works on IPv4 networks and supports
   everything Rails needs (prepared statements, migrations' advisory locks).
   The *direct connection* is IPv6-only unless you buy the IPv4 add-on; the
   *transaction pooler* (port `6543`) needs `DB_PREPARED_STATEMENTS=false`.
3. Put it in `backend/.env` (copied from `.env.example`):

   ```bash
   SUPABASE_DATABASE_URL=postgresql://postgres.<project-ref>:<password>@aws-0-<region>.pooler.supabase.com:5432/postgres?sslmode=require
   ```

4. Create the tables and load the synthetic demo data:

   ```bash
   cd backend
   bin/rails db:migrate
   bin/rails db:seed
   ```

   Supabase already provides the `postgres` database, so `db:create` is not needed.

Everyone on the team shares this one database, so coordinate migrations: pull,
run `bin/rails db:migrate`, and commit the updated `db/structure.sql`.

## 3. Row level security (why the migrations enable it)

Supabase publishes every table in the `public` schema through its auto-generated
REST/GraphQL Data API, callable with the project's public *anon* key. That would
bypass all Rails authorization. Migration `EnableRowLevelSecurity` turns on RLS with
**no policies** for every table, so the Data API can read and write nothing, while
Rails (connected as the table owner) works normally.

**Every new table needs it too.** Add this to the migration that creates the table:

```ruby
execute "ALTER TABLE my_new_table ENABLE ROW LEVEL SECURITY"
```

`test/models/row_level_security_test.rb` fails if any table is missing it, and the
Supabase dashboard's *Security Advisor* should report no "RLS disabled" warnings.

## 4. Tests use a different database

The test suite truncates tables, so it must **never** run against Supabase. Rails
reads the Supabase URL only in the development environment, and
`test/test_helper.rb` refuses to run unless the database name ends in `_test`.

Tests use a disposable PostgreSQL database, set with `TEST_DATABASE_URL`
(default `postgres://bbms:bbms@localhost:5432/bbms_test`). Options:

- **GitHub Actions** runs the suite on every push and pull request — no local setup needed.
- **A local PostgreSQL install** (Postgres.app on macOS, the EDB installer on Windows,
  `apt install postgresql` on Linux) with a `bbms` user, then `bin/rails db:test:prepare`.

## 5. Schema dump

`db/structure.sql` contains only the `public` schema (Supabase's `auth`, `storage`,
etc. are excluded). `pg_dump` must be the same major version as the Supabase server
(see **Project Settings → Infrastructure**) or newer; install a matching PostgreSQL
client if `bin/rails db:migrate` reports a version mismatch.

## 6. Backup and restore (FR-44)

Supabase makes its own daily backups. The project's own demonstration is:

```bash
script/backup.sh                                       # dumps the public schema to tmp/backups/
script/restore.sh tmp/backups/<file>.dump "<scratch-database-url>"
```

Restore into a **scratch** database (a second Supabase project, or a local
`*_restore_check` database); it replaces the target's `public` schema and then runs
`bin/rails bbms:verify_restore`. The script refuses to overwrite the URL in
`SUPABASE_DATABASE_URL` unless you pass `CONFIRM_OVERWRITE=yes`.
