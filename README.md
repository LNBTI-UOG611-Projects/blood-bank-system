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
| Backend | Ruby 4.0, Ruby on Rails 8.1 (API-only) |
| Database | PostgreSQL hosted on Supabase (used as a plain managed PostgreSQL server) |
| Auth (planned) | `has_secure_password` (bcrypt) + signed JWT session tokens |
| Tests (planned) | Minitest (Rails), ESLint (React) |
| Dev environment | Native Windows: RubyInstaller (Ruby+Devkit), Command Prompt, JetBrains RubyMine — see [docs/RUBYMINE.md](docs/RUBYMINE.md) |
| Version control | Git, GitHub |

## Getting Started

### Prerequisites

- RubyInstaller **Ruby+Devkit 4.0.x (x64)**, with `ridk install` completed
- Rails 8.1 (`gem install rails`)
- Node.js 20.19+ or 22.12+
- Git for Windows
- Access to the team Supabase project (ask the project leader for the connection string)
- JetBrains RubyMine (free for non-commercial use)

Full step-by-step setup and common Windows errors: [docs/RUBYMINE.md](docs/RUBYMINE.md).

### Installation (Command Prompt)

```cmd
:: 1. Clone (run this from the folder that should CONTAIN the project, e.g. D:\RubyProjects)
git clone https://github.com/LNBTI-UOG611-Projects/blood-bank-system.git
cd blood-bank-system

:: 2. Backend
cd backend
copy .env.example .env
:: open backend\.env and paste the Supabase Session pooler string (see docs/SUPABASE.md)
bundle install
rails server

:: 3. Frontend (second terminal)
cd frontend
copy .env.example .env
npm install
npm run dev
```

Open http://localhost:5173. The **System check** page should show *API: ok* and *Database: connected*.

> On Windows, write `rails ...` instead of the `bin/rails ...` used in Rails guides: Command Prompt cannot run `bin/rails` directly.

### Never commit

`backend/.env`, `frontend/.env` and `backend/config/master.key` are git-ignored. Share secrets privately, never in Git or group chats.

## Project Structure

```text
blood-bank-system/
├── _bmad/                   BMAD method installation
├── _bmad-output/            BMAD artifacts (the source of truth)
│   ├── specs/                 SPEC.md (controlling specification)
│   └── planning-artifacts/    PRD, UX design (DESIGN.md, EXPERIENCE.md), architecture
├── backend/                 Ruby on Rails 8.1 API
│   ├── app/controllers/api/v1/  JSON endpoints (health so far)
│   ├── app/models/
│   ├── config/                  routes, database (Supabase via .env), CORS
│   ├── db/                      migrations and schema.rb
│   └── test/
├── frontend/                React + Vite
│   └── src/
│       ├── services/            axios client + one file per API area
│       ├── controllers/         hooks (useAuth, useApi)
│       ├── context/             auth provider
│       ├── routes/              role areas and route guard
│       ├── layouts/             app shell, sidebar, navbar
│       ├── components/          shared UI
│       ├── views/               one folder per role
│       ├── theme/               MUI theme from DESIGN.md
│       └── utils/
├── docs/                    BMAD.md, RUBYMINE.md, SUPABASE.md
└── README.md
```

The target structure for each feature is in the [architecture document](_bmad-output/planning-artifacts/architecture/architecture-blood-bank-management-system-2026-12-06/ARCHITECTURE.md) §2.

## Documentation

| Document | Description |
|---|---|
| [BMAD Method](docs/BMAD.md) | Explains the BMAD method we use to plan and build this project |
| [Specification](_bmad-output/specs/spec-blood-bank-management-system/SPEC.md) | Controlling capabilities, constraints and non-goals |
| [PRD](_bmad-output/planning-artifacts/prds/prd-blood-bank-management-system-2026-11-18/prd.md) | Functional requirements (FR-xx) and acceptance criteria (AC-xx) |
| [UX: Experience](_bmad-output/planning-artifacts/ux-designs/ux-Blood-Bank-Management-System-2026-11-27/EXPERIENCE.md) / [Design](_bmad-output/planning-artifacts/ux-designs/ux-Blood-Bank-Management-System-2026-11-27/DESIGN.md) | Behaviour and visual design |
| [Architecture](_bmad-output/planning-artifacts/architecture/architecture-blood-bank-management-system-2026-12-06/ARCHITECTURE.md) | Stack decisions, structure, where each safety rule will be enforced |
| [Development setup](docs/RUBYMINE.md) | Windows + RubyMine setup, running both apps, common errors |
| [Supabase database](docs/SUPABASE.md) | Connecting Rails to Supabase, team database rules |

## Development Approach
 
We use the **BMAD Method** (Breakthrough Method for Agile AI-Driven Development). Instead of prompting an AI to "build a blood inventory page", we write requirements, architecture and acceptance criteria first, and keep every decision in files in this repository. AI assists with drafting and coding, and the team reviews and approves the results.
 
See [docs/BMAD.md](docs/BMAD.md) for details.
 
## Project Status

**Status:** Foundation in place, features in development

- [x] Requirements (SPEC, PRD)
- [x] Design (UX, wireframes)
- [x] Architecture
- [x] Project foundation: Rails API + React app, Supabase connection, end-to-end health check
- [ ] Feature implementation (per PRD, member by member)
- [ ] Testing
- [ ] Final presentation

**Institute:** Lanka Nippon Biztech Institute (LNBTI)

 

