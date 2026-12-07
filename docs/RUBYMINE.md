# Development setup: Windows + RubyMine

Every team member develops on **native Windows** with RubyInstaller, Command Prompt (CMD) and JetBrains RubyMine. There is no WSL or Docker. Follow the steps in order and run each check before moving on. The whole setup takes about 45–60 minutes, most of it downloads.

> Everyone must use the **same Ruby and Rails versions**: Ruby 4.0.x (see `backend/.ruby-version`) and Rails 8.1.x. Different versions cause "works on my machine" bugs.

## 1. Install Ruby + DevKit

1. Download the newest **Ruby+Devkit 4.0.x (x64)** from [rubyinstaller.org/downloads](https://rubyinstaller.org/downloads/). Pick a version with **Devkit** in its name: it contains the compiler some gems need.
2. Choose **Install for me only**. Keep the location `C:\Ruby40-x64`. If the path shown contains a **space**, change it: paths with spaces break some build tools.
3. Tick **Add Ruby executables to your PATH** and keep **MSYS2 development toolchain** ticked.
4. On the last screen keep **Run 'ridk install'** ticked. In the black window, press **Enter** to accept `[1,3]`, wait, then press **Enter** on the empty line to close it.

Check in a **new** CMD window:

```cmd
ruby -v
ridk exec gcc --version
```

Expected: `ruby 4.0.x ... [x64-mingw-ucrt]`, then a `gcc` version line.

## 2. Install Rails, Git and Node.js

```cmd
gem install rails
rails -v
git --version
node -v
```

| Check | Expected |
|---|---|
| `rails -v` | `Rails 8.1.x` |
| `git --version` | Any recent version. If missing, install Git for Windows. |
| `node -v` | `v20.19+` or `v22.12+`. If older, install the LTS from nodejs.org. |

"A new release of RubyGems is available" is only a notice. Ignore it.

## 3. Set up RubyMine

1. Install RubyMine. Choose **Non-commercial use** in the licence dialog (learning counts as non-commercial).
2. **File › Open** the repository root (`blood-bank-system`).
3. **Settings › Languages & Frameworks › Ruby Interpreters**: select `C:\Ruby40-x64\bin\ruby.exe`.
4. **Settings › Tools › Terminal › Shell path**: `cmd.exe`. All project commands are written for CMD.
5. **Settings › Languages & Frameworks › Node.js**: select your Node interpreter.

The repository shares only `.idea/codeStyles/`. Everything else in `.idea/` is personal and git-ignored.

## 4. Clone and run the project

Clone from the folder that should **contain** the project (cloning from inside another `blood-bank-system` folder creates a nested copy):

```cmd
cd D:\RubyProjects
git clone https://github.com/LNBTI-UOG611-Projects/blood-bank-system.git
cd blood-bank-system
```

**Backend** (terminal 1):

```cmd
cd backend
copy .env.example .env
bundle install
rails server
```

Before `rails server`, paste the Supabase **Session pooler** string into `backend\.env` (see [SUPABASE.md](SUPABASE.md)). Check http://localhost:3000/api/v1/health: it must show `"database":"connected"`.

**Frontend** (terminal 2, the **+** button in RubyMine's terminal panel):

```cmd
cd frontend
copy .env.example .env
npm install
npm run dev
```

Open http://localhost:5173. The **System check** page must show *API: ok* and *Database: connected*.

## 5. Everyday Windows notes

| Situation | What to do |
|---|---|
| Rails guides say `bin/rails server` | Write `rails server`. CMD cannot run `bin/rails` directly. |
| You changed the `Gemfile`, `.env` or anything in `config/` except `routes.rb` | Restart `rails server`. Controllers and views reload by themselves. |
| You changed `frontend\.env` | Restart `npm run dev`. Vite reads `.env` only at startup. |
| `rails console` is open and you edited code | Type `reload!` |
| A CMD window seems frozen | Clicking inside CMD starts text selection and **pauses** the program. Press **Esc**. |

## 6. Common errors

| Error | Fix |
|---|---|
| `'ruby'` / `'rails' is not recognized` | Open a **new** CMD window. If it persists, rerun the Ruby installer with the PATH option ticked. |
| `Failed to build gem native extension` | The DevKit is missing: run `ridk install` and press Enter. |
| `rails console`: `cannot load such file -- fiddle/import` | Already fixed in our `Gemfile` (`gem "fiddle"`). Run `bundle install`. |
| `bundle install`: `Could not reach host index.rubygems.org`, then `Could not find gem ...` | A network problem, not a missing gem. Try a mobile hotspot, turn off VPN, run `ipconfig /flushdns`. |
| `could not translate host name "db.<ref>.supabase.co"` | You used the **Direct** connection (IPv6 only). Use the **Session pooler** string. |
| `bad URI (is not URI?)` | `[YOUR-PASSWORD]` is still in `backend\.env`. Replace it, brackets included. |
| `password authentication failed` | Wrong password, or it contains `@ : / # ?`. Reset it to letters and numbers, or encode them (`@` = `%40`). |
| React page: `Request failed with status code 404`, request goes to `localhost:5173/health` | `frontend\.env` is missing, misnamed, or Vite wasn't restarted. |
| React page: `blocked by CORS policy` (browser console) | Restart `rails server` after any change to `config/initializers/cors.rb` or the `Gemfile`. |
| `fatal: You are on a branch yet to be born` / `your current branch appears to be broken` | The folder isn't a proper clone. Delete it and clone again from `D:\RubyProjects`. |

## 7. Git rules for this repository

- Work on your own branch, never directly on `main`. Merge through pull requests.
- **Never commit** `backend/.env`, `frontend/.env` or `backend/config/master.key`. Check with `git check-ignore -v <file>`: it must print a rule.
- Commit `Gemfile.lock`, `package-lock.json` and `db/schema.rb`; never commit `node_modules`, `backend/tmp` or `backend/log`.
