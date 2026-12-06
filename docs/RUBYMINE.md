# Working on BBMS in JetBrains RubyMine

RubyMine is the team IDE for both halves of the project: it supports Ruby on Rails
natively and includes the JavaScript/React tooling from WebStorm, so one window
covers `backend/` (Rails API) and `frontend/` (React + Vite).

## 1. Install the prerequisites

| Tool | Version | Notes |
|---|---|---|
| Ruby | 3.3.6 (see `backend/.ruby-version`) | Use rbenv, asdf, or RubyInstaller (Windows, with the MSYS2 devkit) |
| Bundler | 2.5+ | `gem install bundler` |
| Node.js | 20+ (22 recommended) | For the React frontend |
| Supabase project | — | Hosted PostgreSQL for development — see [SUPABASE.md](SUPABASE.md) |
| PostgreSQL client (`psql`, `pg_dump`) | Same major version as Supabase | Needed for `db/structure.sql` and backups; a local server is only needed to run tests locally |
| RubyMine | 2025.x or newer | JetBrains Student licence is free with a university email |

## 2. Open the project

1. **File › Open…** and select the repository root (`blood-bank-system/`).
2. **Settings › Languages & Frameworks › Ruby Interpreters** (called *Ruby SDK and Gems* in older versions): choose Ruby 3.3.6.
   RubyMine offers to run `bundle install`; accept it.
3. If Rails navigation (models ↔ controllers ↔ tests, generators) is not active,
   use **File › Open…**, select the `backend/` folder and choose **Attach** so it is
   added as a Rails module next to the root project.
4. **Settings › Languages & Frameworks › Node.js**: pick your Node 20+ interpreter.
   RubyMine detects `frontend/package.json`; accept its offer to run `npm install`.
5. **Settings › Languages & Frameworks › JavaScript › Code Quality Tools › ESLint**:
   choose *Automatic ESLint configuration* so `frontend/eslint.config.js` is used.

The repository shares `.idea/runConfigurations/` and `.idea/codeStyles/` (2-space indent,
no semicolons, single quotes in JS). Everything else in `.idea/` stays personal and is git-ignored.

## 3. Configure the database

```bash
cp backend/.env.example backend/.env
```

Set `SUPABASE_DATABASE_URL` in `backend/.env` to your project's **Session pooler**
connection string. The full walkthrough is in [SUPABASE.md](SUPABASE.md).

Optional: browse the tables from RubyMine. Open the **Database** tool window › **+** ›
**Data Source › PostgreSQL**, paste the connection string into the **URL** field
(change the `postgresql://` prefix to `jdbc:postgresql://`, or fill in host, port,
user and password separately), and on the **SSH/SSL** tab tick **Use SSL**.
Treat it as the shared team database: avoid editing rows by hand.

## 4. Shared run configurations

Pick these from the run/debug selector in the toolbar:

| Configuration | What it does |
|---|---|
| **Backend: Migrate and seed (Supabase)** | `bin/rails db:migrate db:seed` — run once, and after pulling new migrations |
| **Backend: Rails server** | API on http://localhost:3000 |
| **Frontend: Vite dev server** | React app on http://localhost:5173 (proxies `/api` to Rails) |
| **Full stack (Rails + React)** | Starts both of the above together |
| **Backend: Rails tests** | Full Minitest suite (needs a disposable local test database — never Supabase; see SUPABASE.md §4) |
| **Frontend: Lint** | ESLint over `frontend/` |
| **Backend: Expiry sweep** | Marks expired units and lapsed 30-minute reservations |

The shell-based configurations need RubyMine's bundled *Shell Script* plugin (enabled by default).
On Windows, set the interpreter path in each configuration to Git Bash or WSL if RubyMine asks.

You can also run a single test from the gutter: open any file under `backend/test/`
and click the green arrow next to a `test "…" do` block. RubyMine creates a Minitest
configuration for it automatically, and the debugger works the same way.

## 5. Sign in

Open http://localhost:5173 and sign in with any seeded account (password `Synthetic#2026`):

| Role | Email |
|---|---|
| Admin | `admin@bbms.test` |
| Blood bank technician (Bank A) | `tech1.a@bbms.test`, `tech2.a@bbms.test` (two are needed to confirm an issue) |
| Blood bank manager (Bank A) | `manager.a@bbms.test` |
| Medical Officer In-Charge (Bank A) | `mo.a@bbms.test` |
| Camp manager (Bank A) | `camp.a@bbms.test` |
| Hospital requester (Hospital 1) | `requester.h1@bbms.test` |
| Donor | `donor1@bbms.test` … `donor10@bbms.test` |
| Sponsor | `sponsor@bbms.test` |

Bank B / Hospital 2 accounts (`*.b@bbms.test`, `requester.h2@bbms.test`) exist to demonstrate institution isolation.

## 6. Useful RubyMine shortcuts for this codebase

- **Navigate › Rails › Related Symbol** (`Ctrl+Alt+Home` / `⌃⌘↑`): jump between a model, its controller and its test.
- **Find in Files** for a requirement ID such as `FR-32` shows every place that implements or tests it.
- **Tools › Run Rails Generator** for new migrations — keep `db/structure.sql` committed afterwards.
