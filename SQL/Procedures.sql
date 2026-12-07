/*
=============================================================================
 GIU Germany Connect - stored procedures and functions
=============================================================================
 This file is intentionally empty of object definitions.

 The previous hand-maintained Procedures.sql had drifted away from the
 database that is actually implemented. The authoritative definitions now
 live in:

     GIU_Germany_Connect_DB/dbo/Functions/
     GIU_Germany_Connect_DB/dbo/StoredProcedures/

 and are compiled into GIU_Germany_Connect_DB.dacpac by the SQL database
 project (GIU_Germany_Connect_DB/GIU_Germany_Connect_DB.sqlproj).

 The generated deployment script SQL/Tables.sql creates the database, tables,
 functions, stored procedures, constraints and indexes in one reproducible
 step. Use the following order:

     1. SQL/Tables.sql        (database + schema + functions + procedures)
     2. SQL/Insertions.sql    (seed data)
     3. SQL/Executions.sql    (procedure smoke tests)

 This placeholder is kept so existing submission instructions that list
 Tables.sql and Procedures.sql keep working: running it after Tables.sql is
 a no-op.
=============================================================================
*/
USE [GIU_Germany_Connect];
GO
