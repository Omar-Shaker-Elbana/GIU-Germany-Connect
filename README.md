# GIU Germany Connect

**Academic Opportunities and Cooperation Portal** – a database-driven ASP.NET Core MVC web application built for the Informatics and Computer Science course (Winter 2026) at the German International University (GIU).

GIU Germany Connect is a single portal where GIU and its German partner universities manage everything around academic cooperation: degree catalogues, student profiles, cooperation agreements, visiting professors, student opportunities (short programs, mobilities, thesis topics), applications, interviews, participations, joint research, notifications and reporting.

---

## 1. What the system does

| Who | What they can do |
|---|---|
| **System Admin** | Register their own account, create students, GIU academics, partner professors and company representatives, view full details of any person, activate / deactivate / suspend accounts, grant extra roles (Topic Provider, Interviewer), update contact details, manage the academic catalogue (faculties, departments, fields, research areas, programs, courses, prerequisites, partner universities, departments and programs), view platform statistics, send notifications |
| **Student** | Maintain a profile (semester, language level, CV, completed courses, skills, interests), browse open opportunities by type, view full details and requirements, see only the opportunities they are eligible for, check readiness for an opportunity (skill match and missing requirements), apply, upload application documents, withdraw a pending application, track applications, interviews and participations, browse funding and recommended thesis topics, view course equivalencies |
| **Cooperation Coordinator** (GIU Academic) | Create mobility agreements, research agreements and general MoUs, attach programs, semesters and research areas to agreements, update agreement status, list agreements expiring soon, view the full cooperation history with a partner university, schedule professor visits, build visit agendas, send visit agendas and record visit outcomes, view partner dashboards, rankings and mobility trends |
| **Program Coordinator** (GIU Academic) | Create short programs and mobility programs, edit opportunities, add eligible programs, fields, prerequisites and required skills, see remaining capacity, review applications, schedule interviews and assign interviewers, accept or reject applications, create participation records, track mobility and program participations, record and decide course equivalencies, link funding, check a student's eligibility, view fill rates and application statistics |
| **Topic Provider** (GIU Academic, Partner Professor or Company Rep) | Submit thesis topics with a supervisor and optional partner co-supervisor, add research areas to topics, view their topics, applicants and topics still without a co-supervisor |
| **Partner Professor** | Request a visit to GIU under an agreement, view the agenda of their visits, join research projects, view their projects, declare research interests, find GIU collaborators, view their university's programs, accept thesis co-supervision requests |
| **Company Representative** | Maintain company details (name, sector, position, location), view their placements and applicants, offer and close placements |
| **Interviewer** | View their assigned interviews and record the outcome and notes of each evaluation |
| **GIU Academic** | Create research projects (registered as principal investigator), add research areas, participants, deadlines and outputs, link projects to funding, declare research interests, find partner collaborators and view upcoming project deadlines |
| **Any user** | Log in and out, upload a profile picture, view notifications and mark them as read |

A person can hold several roles at once (an admin can grant the Topic Provider and Interviewer roles to an existing person). The user picks the active role from the profile menu ("Switch to ..."), and every page and action is limited to the active role.

---

## 2. Features by component

The project is divided into a mandatory **General** component and functional components, as defined in the Milestone 3 brief.

### General
- Admin self-registration (first-time setup only, see [Getting started](#4-getting-started))
- Login / logout with brute-force protection
- Admin creates students, GIU academics, partner professors and company representatives
- Admin views complete person details, including role-specific data
- Admin activates, deactivates or suspends accounts (cannot lock themselves or the last active admin out)
- Admin grants extra roles (Topic Provider, Interviewer), updates a person's contact details and views platform statistics
- Profile picture upload (PNG/JPEG up to 2 MB, or an https URL)
- Notifications: admins send notifications; every user can read them and mark them as read (one or all)

### Component 1 – Academic Catalogue & Student Profiles
- Admin adds degree programs to departments, courses to programs and partner universities
- Admin builds the catalogue structure: faculties, departments, academic fields, research areas, program-to-field classification, course prerequisites, partner departments and partner programs
- Student profile with program, department and faculty
- Student updates current semester, language level and CV
- Student records completed courses and skills, and declares interests

### Component 2 – Cooperation Agreements & Professor Visits
- Mobility agreements: create, update status, list those expiring within N days, full history per partner university
- Research agreements and general MoUs: create them and attach programs, semesters and research areas (cooperation coordinators)
- Professor visits: coordinator schedules a visit and adds agenda items; partner professor requests a visit and views its agenda
- Visit follow-up: notify participants of the agenda, complete a visit with a report and record visit outcomes

### Component 3 – Opportunities & Applications
- Program Coordinators create short programs and mobility programs and add eligible programs
- Topic Providers submit thesis topics
- Program Coordinators edit opportunities and manage their requirements: eligible programs, fields, prerequisite courses, required skills, and remaining capacity
- Students browse open opportunities by type, view details and requirements, view eligible opportunities, check readiness (skill match and missing requirements), apply, upload application documents, withdraw pending applications and view all applications with status
- Students get recommended thesis topics, browse funding opportunities and see their course equivalencies
- Topic Providers view their topics, applicants and topics that still need a co-supervisor; partner professors accept co-supervision requests
- Company Representatives manage their company profile and offer or close placements for their applicants

### Component 4 – Selection, Interviews & Participations
- Coordinators view applications per opportunity, schedule interviews, accept or reject applications and create participations
- Interview desk: assign interviewers to interviews; interviewers see their own interviews and record the outcome and notes
- Participation desk: update mobility status and program participation details (payment, visa, travel), record and decide course equivalencies (including transferred credits) and link funding to a mobility
- Students view their interviews and participations

### Component 5 – Research, Notifications & Reports
- Research: academics create projects and add research areas, participants, deadlines and outputs, and link funding; partner professors join and view projects
- Research interests and collaborators: academics and partner professors declare research interests and find matching collaborators on the other side
- Reports and insights: partner university dashboard, opportunity fill rates, application statistics by opportunity type, top partners, partner activity ranking, mobility trend per year and a faculty dashboard

---

## 3. Technical overview

### Stack
- **Backend:** ASP.NET Core MVC on **.NET 10** (C#, nullable reference types)
- **Data access:** Entity Framework Core 10 (SQL Server provider) with raw ADO.NET calls to the database logic
- **Database:** Microsoft SQL Server (LocalDB by default)
- **Frontend:** Razor views, Bootstrap, custom CSS (`wwwroot/css/site.css`) and small JavaScript helpers
- **Sessions:** server-side ASP.NET Core session, 2-hour idle timeout

### Architecture
The application follows a **database-centric design**. All business rules live in SQL Server as stored procedures and table-valued functions (134 in total: 85 stored procedures and 49 table-valued or scalar functions; 131 are defined by the user stories, plus three authentication procedures: `UserLogin`, `RegisterSystemAdmin`, `UpdateProfilePicture`). Controllers validate input, check the caller's role, call the procedure or function, and turn the result into a success or error message for the user. This keeps the rules in one place and makes them testable from SQL alone.

```
Browser ──► Controller ──► Stored procedure / table function ──► Tables
              │                         ▲
              └── role checks, input validation, error messages
```

### Security
- Role-based access: each controller action checks the active role; users without access get a login redirect or 403
- A middleware re-validates the session's role against the database on every request, so deactivated or suspended accounts are signed out
- Salted SHA-256 password hashing in SQL (legacy plaintext values are upgraded on first login)
- Anti-forgery tokens on all POST forms
- Parameterised SQL everywhere; raw database error text is never shown to users
- Login throttling: 5 failed attempts per account/IP pair and 20 per IP, locked for 15 minutes (in-memory)
- Profile pictures are validated by file signature, stored outside `wwwroot` and served only to logged-in users

### Project structure

```
GIU-Germany-Connect/
├── GIU_Germany_Connect_Web/        ASP.NET Core MVC application
│   ├── Controllers/                One controller per feature area (catalogue, agreements, visits,
│   │                               opportunities, selection, desks, research, reports, ...)
│   ├── Models/                     Entities and view models
│   ├── Views/                      Razor views (Shared/_Layout holds the role-aware navigation)
│   ├── Data/                       EF Core DbContext
│   ├── helpers/                    Validators, login throttle, SQL error mapping, DB clock
│   ├── wwwroot/                    CSS and JavaScript
│   ├── Program.cs                  Pipeline, session and role middleware
│   └── appsettings.json            Connection string
├── GIU_Germany_Connect_DB/         SQL database project (source of truth)
│   └── dbo/Tables | StoredProcedures | Functions
├── Correct_SQL/                    Setup scripts (run these)
│   ├── Tables.sql                  Database and tables
│   ├── Procedures.sql              Functions and stored procedures
│   ├── Insertions.sql              Seed data
│   └── Executions.sql              Smoke tests for the procedures and functions
├── Documents/                      User stories, project overview, EERD and schema
├── Milestones/                     Milestone briefs
├── Extras/                         Older SQL versions and temporary files
└── tests/
    ├── test_files/                 PowerShell test scripts
    └── tests_outputs/              Logs from the last runs
```

---

## 4. Getting started

### Prerequisites
- .NET 10 SDK
- SQL Server or SQL Server LocalDB (included with Visual Studio)
- SSMS, Azure Data Studio or `sqlcmd` for running scripts

### 1. Create the database
The setup scripts are meant for a **fresh install only**. `Correct_SQL/Tables.sql` creates the `GIU_Germany_Connect` database itself, so a database with that name must not already exist.

1. If `GIU_Germany_Connect` already exists, back up anything you need and drop it. Do not create it manually.
2. Run `Correct_SQL/Tables.sql` – database and tables.
3. Run `Correct_SQL/Procedures.sql` – functions and stored procedures.
4. Run `Correct_SQL/Insertions.sql` – demo seed data.
5. Run `Correct_SQL/Executions.sql` – smoke tests for the procedures and functions. It inserts and updates data, so recreate the database (steps 1–4) if you want clean demo data afterwards.

### 2. Configure the connection
The default in `GIU_Germany_Connect_Web/appsettings.json` targets LocalDB:

```json
"DefaultConnection": "Server=(localdb)\\MSSQLLocalDB;Database=GIU_Germany_Connect;Trusted_Connection=True;"
```

Change it if you use another SQL Server instance.

### 3. Run the application
```bash
cd GIU_Germany_Connect_Web
dotnet build
dotnet run
```
Open the URL printed in the console.

### 4. First login
- **Create the first admin:** browse to `/Account/RegisterAdmin`. This page is open only while no System Admin exists; afterwards only admins can use it.
- **Demo accounts:** the seed script creates demo students, GIU academics, partner professors and company representatives (for example `ahmed.hassan@student.giu.example`, `hoda.mansour@giu.example`, `klaus.weber@tu-berlin.example`, `hana.youssef@technova.example`). They all share the demo password set in `Insertions.sql`. If you ran `Executions.sql`, the first student's email is now `ahmed.hassan.updated@student.giu.example`. Change or remove this before any real deployment.

### Regenerating the deployment script
This produces a full deployment script from the database project. It does not update the setup scripts in `Correct_SQL/` (which the tests and the setup steps above use), so update those separately. After changing the database project:

```powershell
dotnet build GIU_Germany_Connect_DB/GIU_Germany_Connect_DB.sqlproj
sqlpackage /Action:Script `
  /SourceFile:GIU_Germany_Connect_DB/bin/Debug/GIU_Germany_Connect_DB.dacpac `
  /TargetServerName:<server> /TargetDatabaseName:GIU_Germany_Connect `
  /OutputPath:Extras/Generated_Tables.sql
```

---

## 5. Data model in brief

The schema has 67 tables. The main groups are:

- **People:** `Person` with role tables (`Student`, `GIU_Academic`, `Partner_Professor`, `Company_Rep`, `System_Admin`, `Topic_Provider`, `Interviewer`)
- **Academic structure:** `Faculty` → `Department` → `Program` → `Course`, plus `Field`, `Skill` and prerequisites
- **Universities:** `University` with `GIU` and `Partner_University` subtypes, partner departments and programs
- **Agreements:** `Cooperation_Agreement` with `Mobility_Agreement`, `Research_Agreement` and `General_MoU` subtypes
- **Opportunities:** `Opportunity` with `Short_Program`, `Mobility_Program` and `Thesis_Topic` subtypes, plus eligibility rules (programs, prerequisite courses, skills, languages)
- **Selection:** `Application`, `Application_Document`, `Interview`, `Participation` (with `Mobility` and `Program_Participation`), `Course_Equivalency`
- **Research & funding:** `Research_Project`, `Research_Output`, `Funding_Opportunity`
- **Visits:** `Professor_Visit`, `Agenda_Item`, `Visit_Outcome`
- **System:** `Notification`

---

## 6. Testing

The `tests/test_files/` folder holds three non-invasive PowerShell test harnesses. None of them edit application source: each builds the web project, deploys disposable localhost databases from `Correct_SQL/`, starts a temporary app instance and exercises the system over HTTP and SQL. The configured development database is never touched.

| Script | Scope | Last result |
|---|---|---|
| `general-component2-test.ps1` | General component and Component 2 | 231 passed, 0 failed |
| `comprehensive-project-test.ps1` | All five components, plus a static inventory of every controller action, view, model, helper and database object | 590 passed, 0 failed |
| `full-scale-test.ps1` | Every implemented controller action, seed data and function assertions, and `Executions.sql` | 607 passed, 1 note (`OPP-024`: the admin opportunity management list returned a redirect instead of HTTP 200) of 608 |

Requirements: .NET SDK, `sqlcmd`, `curl.exe` and SQL Server on localhost.

```powershell
cd tests/test_files
powershell -ExecutionPolicy Bypass -File .\full-scale-test.ps1            # add -KeepDb to keep the test databases
```

Logs from the last runs are in `tests/tests_outputs/`.

---

## 7. Course context
This repository is the Milestone 3 submission. The briefs are in `Milestones/` and the user stories are in `Documents/User_Stories.pdf`:

- `milestone1.pdf` – first milestone brief
- `milestone2.pdf` – database milestone
- `milestone3.pdf` – web application milestone

Each team member is responsible for one component plus the General component.

## 8. Notes
- Passwords are hashed in the database with a salted SHA-256, which is acceptable for coursework; a production system should use a slow password hash such as PBKDF2 or bcrypt.
- The login throttle is in memory and resets when the app restarts.
- Uploaded profile pictures are stored under `GIU_Germany_Connect_Web/App_Data/avatars/`, which is git-ignored.
