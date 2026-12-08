# GIU-Germany-Connect

## Database setup

`GIU_Germany_Connect_DB/` is the authoritative SQL database project (tables,
functions and stored procedures, including the authentication additions).

`SQL/Tables.sql` is the deployment script generated from that project. It is
intended for a **fresh, empty database only**: it creates the
`GIU_Germany_Connect` database, creates every object, and applies database
options. It is not idempotent; do not run it against an already populated
database. The scripts never drop a database or erase data automatically.

To deploy to a clean development database:

1. Create or reset an empty database yourself (for example, drop and recreate
   `GIU_Germany_Connect` in SSMS or `sqlcmd`).
2. Run `SQL/Tables.sql` — database, tables, functions and stored procedures.
3. Run `SQL/Insertions.sql` — seed data.
4. Run `SQL/Executions.sql` — procedure smoke tests.

`SQL/Procedures.sql` is kept only as a documented placeholder for the old
submission layout; all procedure definitions are in `SQL/Tables.sql`.

To regenerate the deployment script after changing the database project:

```powershell
dotnet build GIU_Germany_Connect_DB/GIU_Germany_Connect_DB.sqlproj
sqlpackage /Action:Script `
  /SourceFile:GIU_Germany_Connect_DB/bin/Debug/GIU_Germany_Connect_DB.dacpac `
  /TargetServerName:<server> /TargetDatabaseName:GIU_Germany_Connect `
  /OutputPath:SQL/Tables.sql
```
