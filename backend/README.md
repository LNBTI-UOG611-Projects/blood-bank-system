# BBMS backend — Ruby on Rails API

Rails 8.1 API-only app using PostgreSQL on Supabase. See the root README for the full
picture, [`docs/SUPABASE.md`](../docs/SUPABASE.md) for the database and
[`docs/RUBYMINE.md`](../docs/RUBYMINE.md) for IDE setup.

```bash
cp .env.example .env           # set SUPABASE_DATABASE_URL
bundle install
bin/rails db:migrate db:seed   # create tables in Supabase, load synthetic data
bin/rails server -p 3000       # http://localhost:3000/api/v1
bin/rails test                 # Minitest suite — uses TEST_DATABASE_URL, never Supabase
```

| Path | Purpose |
|---|---|
| `app/controllers/api/v1/` | JSON endpoints; role (`allow!`) and institution (`scoped!`) checks |
| `app/services/` | Every critical mutation + its audit event in one transaction |
| `app/models/` | Validations and state-transition tables (PRD §5) |
| `app/serializers/view.rb` | Role-appropriate JSON views |
| `db/structure.sql` | Authoritative schema (keeps the audit trigger) |
| `lib/tasks/bbms.rake` | `bbms:sweep` (expiry), `bbms:verify_restore` |
| `script/backup.sh`, `script/restore.sh` | FR-44 backup/restore demonstration (restore into a scratch database) |

Run the expiry sweep every minute in any long-running environment (cron or a scheduler):

```bash
bin/rails bbms:sweep
```
