# GIU Germany Connect

**Academic Opportunities and Cooperation Portal** – a database-driven ASP.NET Core MVC web application built for the Informatics and Computer Science course (Winter 2026) at the German International University (GIU).

GIU Germany Connect is a single portal where GIU and its German partner universities manage everything around academic cooperation: degree catalogues, student profiles, cooperation agreements, visiting professors, student opportunities (short programs, mobilities, thesis topics), applications, interviews, participations, joint research, notifications and reporting.

---

## 1. What the system does

| Who | What they can do |
|---|---|
| **System Admin** | Register their own account, create students, GIU academics, partner professors and company representatives, view full details of any person, activate / deactivate / suspend accounts, manage the academic catalogue (programs, courses, partner universities), send notifications |
| **Student** | Maintain a profile (semester, language level, CV, completed courses, skills), browse open opportunities by type, view full details and requirements, see only the opportunities they are eligible for, apply, withdraw a pending application, track applications, interviews and participations |
| **Cooperation Coordinator** (GIU Academic) | Create mobility agreements, update agreement status, list agreements expiring soon, view the full cooperation history with a partner university, schedule professor visits, build visit agendas, view partner and fill-rate dashboards |
| **Program Coordinator** (GIU Academic) | Create short programs and mobility programs, add eligible programs to opportunities, review applications, schedule interviews, accept or reject applications, create participation records |
| **Topic Provider** (GIU Academic, Partner Professor or Company Rep) | Submit thesis topics with a supervisor and optional partner co-supervisor |
| **Partner Professor** | Request a visit to GIU under an agreement, view the agenda of their visits, join research projects, view their projects |
| **GIU Academic** | Create research projects (registered as principal investigator) |
| **Any user** | Log in and out, upload a profile picture, view notifications and mark them as read |

A person can hold several roles at once. The user picks the active role from the profile menu ("Switch to ..."), and every page and action is limited to the active role.

---

## 2. Features by component

The project is divided into a mandatory **General** component and functional components, as defined in the Milestone 3 brief.

### General
- Admin self-registration (first-time setup only, see [Getting started](#4-getting-started))
- Login / logout with brute-force protection
- Admin creates students, GIU academics, partner professors and company representatives
- Admin views complete person details, including role-specific data
- Admin activates, deactivates or suspends accounts (cannot lock themselves or the last active admin out)
- Profile picture upload (PNG/JPEG up to 2 MB, or an https URL)

### Component 1 – Academic Catalogue & Student Profiles
- Admin adds degree programs to departments, courses to programs and partner universities
- Student profile with program, department and faculty
- Student updates current semester, language level and CV
- Student records completed courses and skills

### Component 2 – Cooperation Agreements & Professor Visits
- Mobility agreements: create, update status, list those expiring within N days, full history per partner university
- Professor visits: coordinator schedules a visit and adds agenda items; partner professor requests a visit and views its agenda

### Component 3 – Opportunities & Applications
- Program Coordinators create short programs and mobility programs and add eligible programs
- Topic Providers submit thesis topics
- Students browse open opportunities by type, view details and requirements, view eligible opportunities, apply, withdraw pending applications and view all applications with status

### Also included in the codebase
- **Selection & participations:** coordinators view applications per opportunity, schedule interviews, accept or reject, create participations; students view their interviews and participations
- **Notifications:** admins send notifications; every user can read them and mark them as read
- **Research:** academics create research projects; partner professors join and view them
- **Reports:** partner university dashboard and opportunity fill rates

---

## 3. Technical overview

### Stack
- **Backend:** ASP.NET Core MVC on **.NET 10** (C#, nullable reference types)
- **Data access:** Entity Framework Core 10 (SQL Server provider) with raw ADO.NET calls to the database logic
- **Database:** Microsoft SQL Server (LocalDB by default)
- **Frontend:** Razor views, Bootstrap, custom CSS (`wwwroot/css/site.css`) and small JavaScript helpers
- **Sessions:** server-side ASP.NET Core session, 2-hour idle timeout

### Architecture
The application follows a **database-centric design**. All business rules live in SQL Server as stored procedures and table-valued functions (131 defined by the user stories, plus three authentication procedures: `UserLogin`, `RegisterSystemAdmin`, `UpdateProfilePicture`). Controllers validate input, check the caller's role, call the procedure or function, and turn the result into a success or error message for the user. This keeps the rules in one place and makes them testable from SQL alone.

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
│   ├── Controllers/                One controller per feature area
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
├── SQL/
│   ├── Tables.sql                  Generated full deployment script
│   ├── Insertions.sql              Copy of the seed data
│   └── Executions.sql              Copy of the smoke tests
├── Documents/                      User stories, project overview, EERD and schema
├── Milestones/                     Milestone briefs
├── Extras/                         Older SQL versions and temporary files
└── tests/                          PowerShell test scripts and their result logs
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
dotnet run
```
Open the URL printed in the console.

### 4. First login
- **Create the first admin:** browse to `/Account/RegisterAdmin`. This page is open only while no System Admin exists; afterwards only admins can use it.
- **Demo accounts:** the seed script creates demo students, GIU academics, partner professors and company representatives (for example `ahmed.hassan@student.giu.example`, `hoda.mansour@giu.example`, `klaus.weber@tu-berlin.example`, `hana.youssef@technova.example`). They all share the demo password set in `Insertions.sql`. If you ran `Executions.sql`, the first student's email is now `ahmed.hassan.updated@student.giu.example`. Change or remove this before any real deployment.

### Regenerating the deployment script
This updates `SQL/Tables.sql` only, not the setup scripts in `Correct_SQL/`, so update those separately. After changing the database project:

```powershell
dotnet build GIU_Germany_Connect_DB/GIU_Germany_Connect_DB.sqlproj
sqlpackage /Action:Script `
  /SourceFile:GIU_Germany_Connect_DB/bin/Debug/GIU_Germany_Connect_DB.dacpac `
  /TargetServerName:<server> /TargetDatabaseName:GIU_Germany_Connect `
  /OutputPath:SQL/Tables.sql
```

---

## 5. Data model in brief

The schema has about 70 tables. The main groups are:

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

## 6. Course context
This repository is the Milestone 3 submission. The briefs are in `Milestones/` and the user stories are in `Documents/User_Stories.pdf`:

- `milestone1.pdf` – first milestone brief
- `milestone2.pdf` – database milestone
- `milestone3.pdf` – web application milestone

Each team member is responsible for one component plus the General component.

## 7. Notes
- Passwords are hashed in the database with a salted SHA-256, which is acceptable for coursework; a production system should use a slow password hash such as PBKDF2 or bcrypt.
- The login throttle is in memory and resets when the app restarts.
- Uploaded profile pictures are stored under `GIU_Germany_Connect_Web/App_Data/avatars/`, which is git-ignored.