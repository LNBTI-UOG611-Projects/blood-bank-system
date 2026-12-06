# Blood Bank Management System (BBMS)
 
A web-based system for managing blood donors, blood inventory, and blood requests in a Sri Lankan context, built as an IT degree group project at Lanka Nippon Biztech Institute (LNBTI).
 
> [!IMPORTANT]
> This is an academic project. It uses **synthetic (fake) data only**. Do not enter real donor or patient information.
 
---
 
## Table of Contents
 
- [About the Project](#about-the-project)
- [Problem Statement](#problem-statement)
- [Key Features](#key-features)
- [User Roles](#user-roles)
- [Tech Stack](#tech-stack)
- [Getting Started](#getting-started)
- [Project Structure](#project-structure)
- [Documentation](#documentation)
- [Development Approach](#development-approach)
- [Project Status](#project-status)
- [Team](#team)
- [License](#license)
---
 
## About the Project
 
BBMS helps a blood bank keep track of who donates, what is in stock, and where each unit goes. A blood bank system is **safety-critical**, so the design focuses on:
 
- **Traceability:** which donor, which blood unit, which patient
- **Strict expiry rules:** expired units can never be issued
- **Audit trails:** a record of who did what and when
- **Privacy:** donor data is visible only to people who need it
The system is CRUD-driven (Create, Read, Update, Delete), with all records stored in a database.
 
## Problem Statement

Blood banks that rely on manual records struggle to track donors, monitor expiry dates and respond quickly to emergency requests, which leads to wasted blood and delayed treatment. BBMS provides a single web-based system that tracks every blood unit from donor to patient, enforces expiry and issuing rules, and protects donor privacy.
 
 
## Key Features
 

 
### Donor Management
- Register, view, update and delete donor records
- Track donation history and donor eligibility
### Blood Inventory
- Record each blood unit with blood group, component and collection date
- Track expiry dates and flag units close to expiry
- Prevent issuing of expired units
### Blood Requests and Issuing
- Create and manage blood requests from hospitals (no patient identity)
- High-urgency requests first, first-in first-out within each urgency
- Units offered earliest-expiry-first (FEFO) for a technician to select
- Two different technicians must initiate and confirm each prototype issue
### Camps, Sponsors and Call-ups
- Camp planning with Medical Officer approval before publication
- Non-monetary sponsorship offers
- Human-reviewed, consent-aware simulated SMS call-ups

### Security and Auditing
- Role-based and institution-scoped access, enforced by the API
- Append-only audit log of important actions
## User Roles

Eight roles, each with least-privilege access enforced by the Rails API (PRD §2.2):

| Role | What they can do |
|---|---|
| **Donor** | Register, manage own profile and SMS consent, view own donation history and published camps, preregister, answer call-ups |
| **Sponsor** | Register, view published camps, offer and track non-monetary support |
| **Hospital requester** | Submit and track blood requests (no patient identity), view aggregate stock of the assigned bank |
| **Medical Officer In-Charge** | Maintain donor records, review candidate donors, run simulated call-up campaigns, approve camps |
| **Blood bank technician** | Record donations and supplied screening status, manage units, work the request queue, reserve units, initiate/confirm issues (two different technicians) |
| **Camp manager** | Plan camps, manage registrations and outcomes, simulated camp notices, sponsor offers |
| **Blood bank manager** | Monitor stock and risks, override request priority with a reason, release reservations |
| **Admin** | Provision accounts and institutions, manage rule sets, read the audit log |

## Tech Stack

| Layer | Technology |
|---|---|
| Frontend | React 19, Vite, Material UI, React Router, axios |
| Backend | Ruby 3.3, Ruby on Rails 8.1 (API-only) |
| Database | PostgreSQL hosted on Supabase (used as a plain managed PostgreSQL server) |
| Auth | `has_secure_password` (bcrypt) + signed JWT session tokens, Rack::Attack login throttling |
| Tests | Minitest (Rails), ESLint (React) |
| IDE | JetBrains RubyMine — see [docs/RUBYMINE.md](docs/RUBYMINE.md) |
| Version control / CI | Git, GitHub, GitHub Actions |

## Getting Started

### Prerequisites

- Ruby 3.3.6 and Bundler
- Node.js 20+ (22 recommended)
- A Supabase project — setup: [docs/SUPABASE.md](docs/SUPABASE.md)
- PostgreSQL client tools (`psql`, `pg_dump`) matching the Supabase server version
- JetBrains RubyMine (recommended) — setup guide: [docs/RUBYMINE.md](docs/RUBYMINE.md)

### Installation

```bash
# 1. Clone the repository
git clone https://github.com/LNBTI-UOG611-Projects/blood-bank-system.git
cd blood-bank-system

# 2. Backend: configure Supabase, install gems, create tables, load synthetic data
cd backend
cp .env.example .env          # then set SUPABASE_DATABASE_URL (see docs/SUPABASE.md)
bundle install
bin/rails db:migrate db:seed

# 3. Start the API on http://localhost:3000
bin/rails server -p 3000

# 4. In a second terminal: frontend on http://localhost:5173
cd frontend
cp .env.example .env
npm install
npm run dev
```

In RubyMine, the shared **Full stack (Rails + React)** run configuration starts both servers.

Sign in with any seeded account, for example `tech1.a@bbms.test` / `Synthetic#2026`.
The full list of demo accounts is in [docs/RUBYMINE.md](docs/RUBYMINE.md#5-sign-in).

### Tests

Tests never touch Supabase: they need a disposable PostgreSQL test database (they also run automatically in GitHub Actions). See [docs/SUPABASE.md](docs/SUPABASE.md#4-tests-use-a-different-database).

```bash
cd backend && bin/rails test          # authorization, state rules, concurrency, audit
cd frontend && npm run lint && npm run build
```

## Project Structure

```text
blood-bank-system/
├── .github/                 CI workflow, PR template, BMAD agent definitions
├── .idea/runConfigurations/ Shared RubyMine run configurations
├── _bmad/                   BMAD method installation
├── _bmad-output/            BMAD artifacts
│   ├── specs/                 SPEC.md (controlling specification)
│   └── planning-artifacts/    PRD, UX design (DESIGN.md, EXPERIENCE.md), architecture
├── backend/                 Ruby on Rails API
│   ├── app/
│   │   ├── controllers/api/v1/  JSON endpoints (admin/ namespace for Admin)
│   │   ├── models/              Validations and state machines
│   │   ├── serializers/         Role-appropriate JSON views
│   │   └── services/            Audited, transactional business operations
│   ├── config/
│   ├── db/                      Migrations, structure.sql, synthetic seeds
│   ├── lib/                     Errors, vocabularies, rake tasks
│   ├── script/                  Backup / restore
│   └── test/                    Minitest suite
├── frontend/                React + Vite
│   └── src/
│       ├── components/          Shared UI (tables, dialogs, status chips)
│       ├── context/             Auth provider
│       ├── controllers/         Hooks (useAuth, useApi)
│       ├── layouts/             App shell, role sidebar
│       ├── routes/              Role areas and route guard
│       ├── services/            API client
│       ├── theme/               Design tokens from DESIGN.md
│       ├── utils/
│       └── views/               One folder per role
├── docs/                    BMAD.md, RUBYMINE.md, SUPABASE.md
└── README.md
```

## Documentation

| Document | Description |
|---|---|
| [BMAD Method](docs/BMAD.md) | Explains the BMAD method we use to plan and build this project |
| [Specification](_bmad-output/specs/spec-blood-bank-management-system/SPEC.md) | Controlling capabilities, constraints and non-goals |
| [PRD](_bmad-output/planning-artifacts/prds/prd-blood-bank-management-system-2026-11-18/prd.md) | Functional requirements (FR-xx) and acceptance criteria (AC-xx) |
| [UX: Experience](_bmad-output/planning-artifacts/ux-designs/ux-Blood-Bank-Management-System-2026-11-27/EXPERIENCE.md) / [Design](_bmad-output/planning-artifacts/ux-designs/ux-Blood-Bank-Management-System-2026-11-27/DESIGN.md) | Behaviour and visual design |
| [Architecture](_bmad-output/planning-artifacts/architecture/architecture-blood-bank-management-system-2026-12-06/ARCHITECTURE.md) | Stack decisions, structure, where each safety rule is enforced |
| [RubyMine setup](docs/RUBYMINE.md) | IDE setup, run configurations, demo accounts |
| [Supabase database](docs/SUPABASE.md) | Connecting Rails to Supabase, row level security, tests, backups |

## Development Approach
 
We use the **BMAD Method** (Breakthrough Method for Agile AI-Driven Development). Instead of prompting an AI to "build a blood inventory page", we write requirements, architecture and acceptance criteria first, and keep every decision in files in this repository. AI assists with drafting and coding, and the team reviews and approves the results.
 
See [docs/BMAD.md](docs/BMAD.md) for details.
 
## Project Status
 

 
**Status:** In development
 
- [x] Requirements
- [x] Design
- [x] Architecture
- [ ] Implementation (core Must-have flows in place; see the architecture doc for deferred Should items)
- [ ] Testing
- [ ] Final presentation


 
**Institute:** Lanka Nippon Biztech Institute (LNBTI)

 

