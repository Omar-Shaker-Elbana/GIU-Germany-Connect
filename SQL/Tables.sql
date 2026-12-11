/*
=============================================================================
 GIU Germany Connect - authoritative database deployment script
=============================================================================
 Generated from GIU_Germany_Connect_DB/GIU_Germany_Connect_DB.sqlproj (DACPAC).
 This file replaces the previously hand-maintained Tables.sql content.

 It creates the database if it does not exist and then creates every object
 (tables, functions, stored procedures, constraints and indexes) from the SQL
 database project. It is intended for a fresh, empty database only and is not
 idempotent; do not run it against an already populated database. Run
 SQL/Insertions.sql afterwards for the seed data and SQL/Executions.sql for the
 procedure smoke tests.

 SQL/Procedures.sql no longer contains object definitions; it points here.
=============================================================================
*/
IF DB_ID(N'GIU_Germany_Connect') IS NULL
    CREATE DATABASE [GIU_Germany_Connect];
GO
USE [GIU_Germany_Connect];
GO
SET ANSI_NULLS, ANSI_PADDING, ANSI_WARNINGS, ARITHABORT, CONCAT_NULL_YIELDS_NULL, QUOTED_IDENTIFIER ON;

SET NUMERIC_ROUNDABORT OFF;


GO

GO
GO


GO
IF EXISTS (SELECT 1
           FROM   [master].[dbo].[sysdatabases]
           WHERE  [name] = N'GIU_Germany_Connect')
    BEGIN
        ALTER DATABASE [GIU_Germany_Connect]
            SET AUTO_CLOSE ON 
            WITH ROLLBACK IMMEDIATE;
    END


GO
USE [GIU_Germany_Connect];


GO
IF EXISTS (SELECT 1
           FROM   [master].[dbo].[sysdatabases]
           WHERE  [name] = N'GIU_Germany_Connect')
    BEGIN
        ALTER DATABASE [GIU_Germany_Connect]
            SET ANSI_NULLS ON,
                QUOTED_IDENTIFIER ON,
                RECOVERY SIMPLE 
            WITH ROLLBACK IMMEDIATE;
    END


GO
PRINT N'Creating Table [dbo].[Agenda_Item]...';


GO
CREATE TABLE [dbo].[Agenda_Item] (
    [visit_id]      INT           NOT NULL,
    [seq_no]        INT           NOT NULL,
    [activity_type] VARCHAR (50)  NULL,
    [title]         VARCHAR (200) NULL,
    [date_time]     DATETIME      NULL,
    [location]      VARCHAR (100) NULL,
    [audience]      VARCHAR (100) NULL,
    PRIMARY KEY CLUSTERED ([visit_id] ASC, [seq_no] ASC)
);


GO
PRINT N'Creating Table [dbo].[Application]...';


GO
CREATE TABLE [dbo].[Application] (
    [app_id]        INT           IDENTITY (1, 1) NOT NULL,
    [app_date]      DATE          NULL,
    [status]        VARCHAR (50)  NULL,
    [decision_date] DATE          NULL,
    [info]          VARCHAR (500) NULL,
    [student_id]    INT           NOT NULL,
    [opp_id]        INT           NOT NULL,
    PRIMARY KEY CLUSTERED ([app_id] ASC),
    UNIQUE NONCLUSTERED ([student_id] ASC, [opp_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Application_Document]...';


GO
CREATE TABLE [dbo].[Application_Document] (
    [app_id]      INT           NOT NULL,
    [doc_type]    VARCHAR (50)  NOT NULL,
    [file_ref]    VARCHAR (300) NULL,
    [upload_date] DATE          NULL,
    PRIMARY KEY CLUSTERED ([app_id] ASC, [doc_type] ASC)
);


GO
PRINT N'Creating Table [dbo].[Company_Rep]...';


GO
CREATE TABLE [dbo].[Company_Rep] (
    [person_id]    INT           NOT NULL,
    [company_name] VARCHAR (150) NULL,
    [sector]       VARCHAR (100) NULL,
    [position]     VARCHAR (100) NULL,
    [location]     VARCHAR (100) NULL,
    PRIMARY KEY CLUSTERED ([person_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Completed_Course]...';


GO
CREATE TABLE [dbo].[Completed_Course] (
    [student_id] INT NOT NULL,
    [course_id]  INT NOT NULL,
    PRIMARY KEY CLUSTERED ([student_id] ASC, [course_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Conducts_Interview]...';


GO
CREATE TABLE [dbo].[Conducts_Interview] (
    [interviewer_id] INT NOT NULL,
    [interview_id]   INT NOT NULL,
    PRIMARY KEY CLUSTERED ([interviewer_id] ASC, [interview_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Cooperation_Agreement]...';


GO
CREATE TABLE [dbo].[Cooperation_Agreement] (
    [agreement_id]   INT           IDENTITY (1, 1) NOT NULL,
    [title]          VARCHAR (200) NULL,
    [scope]          VARCHAR (500) NULL,
    [start_date]     DATE          NOT NULL,
    [end_date]       DATE          NOT NULL,
    [status]         VARCHAR (30)  NULL,
    [partner_uni_id] INT           NOT NULL,
    [coordinator_id] INT           NULL,
    PRIMARY KEY CLUSTERED ([agreement_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Course]...';


GO
CREATE TABLE [dbo].[Course] (
    [course_id]    INT           IDENTITY (1, 1) NOT NULL,
    [code]         VARCHAR (20)  NULL,
    [title]        VARCHAR (150) NULL,
    [credit_hours] INT           NULL,
    [level]        INT           NULL,
    [program_id]   INT           NULL,
    PRIMARY KEY CLUSTERED ([course_id] ASC),
    UNIQUE NONCLUSTERED ([code] ASC)
);


GO
PRINT N'Creating Table [dbo].[Course_Equivalency]...';


GO
CREATE TABLE [dbo].[Course_Equivalency] (
    [part_id]             INT            NOT NULL,
    [host_course_title]   VARCHAR (150)  NOT NULL,
    [host_credits]        DECIMAL (4, 1) NULL,
    [transferred_credits] DECIMAL (4, 1) NULL,
    [approval_status]     VARCHAR (50)   NULL,
    [giu_course_id]       INT            NULL,
    PRIMARY KEY CLUSTERED ([part_id] ASC, [host_course_title] ASC)
);


GO
PRINT N'Creating Table [dbo].[Department]...';


GO
CREATE TABLE [dbo].[Department] (
    [dept_id]     INT           IDENTITY (1, 1) NOT NULL,
    [name]        VARCHAR (150) NULL,
    [description] VARCHAR (500) NULL,
    [faculty_id]  INT           NULL,
    PRIMARY KEY CLUSTERED ([dept_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Faculty]...';


GO
CREATE TABLE [dbo].[Faculty] (
    [faculty_id]  INT           IDENTITY (1, 1) NOT NULL,
    [name]        VARCHAR (150) NULL,
    [description] VARCHAR (500) NULL,
    PRIMARY KEY CLUSTERED ([faculty_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Field]...';


GO
CREATE TABLE [dbo].[Field] (
    [field_id]    INT           IDENTITY (1, 1) NOT NULL,
    [name]        VARCHAR (100) NULL,
    [description] VARCHAR (500) NULL,
    PRIMARY KEY CLUSTERED ([field_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Fund_Supports_Mobility]...';


GO
CREATE TABLE [dbo].[Fund_Supports_Mobility] (
    [fund_id] INT NOT NULL,
    [part_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([fund_id] ASC, [part_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Funding_Opportunity]...';


GO
CREATE TABLE [dbo].[Funding_Opportunity] (
    [fund_id]                INT             IDENTITY (1, 1) NOT NULL,
    [name]                   VARCHAR (100)   NULL,
    [agency]                 VARCHAR (100)   NULL,
    [type]                   VARCHAR (50)    NULL,
    [amount]                 DECIMAL (15, 2) NULL,
    [deadline]               DATE            NULL,
    [eligibility_conditions] VARCHAR (255)   NULL,
    [status]                 VARCHAR (50)    NULL,
    PRIMARY KEY CLUSTERED ([fund_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[General_MoU]...';


GO
CREATE TABLE [dbo].[General_MoU] (
    [agreement_id]  INT           NOT NULL,
    [intent]        VARCHAR (500) NULL,
    [collab_scope]  VARCHAR (500) NULL,
    [renewal_terms] VARCHAR (300) NULL,
    PRIMARY KEY CLUSTERED ([agreement_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[GIU]...';


GO
CREATE TABLE [dbo].[GIU] (
    [uni_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([uni_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[GIU_Academic]...';


GO
CREATE TABLE [dbo].[GIU_Academic] (
    [person_id]     INT          NOT NULL,
    [academic_rank] VARCHAR (50) NULL,
    [dept_id]       INT          NULL,
    PRIMARY KEY CLUSTERED ([person_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[GIU_Interest]...';


GO
CREATE TABLE [dbo].[GIU_Interest] (
    [academic_id] INT NOT NULL,
    [area_id]     INT NOT NULL,
    PRIMARY KEY CLUSTERED ([academic_id] ASC, [area_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[GIU_Participates]...';


GO
CREATE TABLE [dbo].[GIU_Participates] (
    [academic_id] INT          NOT NULL,
    [project_id]  INT          NOT NULL,
    [role]        VARCHAR (50) NULL,
    PRIMARY KEY CLUSTERED ([academic_id] ASC, [project_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Interview]...';


GO
CREATE TABLE [dbo].[Interview] (
    [interview_id]  INT           IDENTITY (1, 1) NOT NULL,
    [date]          DATE          NULL,
    [time]          TIME (7)      NULL,
    [location_mode] VARCHAR (50)  NULL,
    [outcome]       VARCHAR (255) NULL,
    [notes]         VARCHAR (500) NULL,
    [app_id]        INT           NOT NULL,
    PRIMARY KEY CLUSTERED ([interview_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Interviewer]...';


GO
CREATE TABLE [dbo].[Interviewer] (
    [interviewer_id] INT          IDENTITY (1, 1) NOT NULL,
    [role]           VARCHAR (50) NULL,
    [person_id]      INT          NULL,
    PRIMARY KEY CLUSTERED ([interviewer_id] ASC),
    UNIQUE NONCLUSTERED ([person_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Mob_Agr_Program]...';


GO
CREATE TABLE [dbo].[Mob_Agr_Program] (
    [agreement_id] INT NOT NULL,
    [program_id]   INT NOT NULL,
    PRIMARY KEY CLUSTERED ([agreement_id] ASC, [program_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Mob_Agr_Semester]...';


GO
CREATE TABLE [dbo].[Mob_Agr_Semester] (
    [agreement_id] INT          NOT NULL,
    [semester]     VARCHAR (30) NOT NULL,
    PRIMARY KEY CLUSTERED ([agreement_id] ASC, [semester] ASC)
);


GO
PRINT N'Creating Table [dbo].[Mobility]...';


GO
CREATE TABLE [dbo].[Mobility] (
    [part_id]           INT           NOT NULL,
    [pre_travel_status] VARCHAR (50)  NULL,
    [during_status]     VARCHAR (50)  NULL,
    [post_status]       VARCHAR (50)  NULL,
    [final_outcome]     VARCHAR (300) NULL,
    [host_uni_id]       INT           NULL,
    PRIMARY KEY CLUSTERED ([part_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Mobility_Agreement]...';


GO
CREATE TABLE [dbo].[Mobility_Agreement] (
    [agreement_id]        INT           NOT NULL,
    [exchange_terms]      VARCHAR (500) NULL,
    [double_degree_terms] VARCHAR (500) NULL,
    [seat_quota]          INT           NULL,
    [tuition_arrangement] VARCHAR (300) NULL,
    PRIMARY KEY CLUSTERED ([agreement_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Mobility_Program]...';


GO
CREATE TABLE [dbo].[Mobility_Program] (
    [opp_id]         INT          NOT NULL,
    [mobility_type]  VARCHAR (50) NULL,
    [duration]       VARCHAR (50) NULL,
    [sending_uni_id] INT          NULL,
    [host_uni_id]    INT          NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Notification]...';


GO
CREATE TABLE [dbo].[Notification] (
    [notif_id]     INT           IDENTITY (1, 1) NOT NULL,
    [message]      VARCHAR (500) NULL,
    [timestamp]    DATETIME      NULL,
    [category]     VARCHAR (50)  NULL,
    [urgency]      VARCHAR (20)  NULL,
    [read_status]  VARCHAR (10)  NULL,
    [recipient_id] INT           NULL,
    PRIMARY KEY CLUSTERED ([notif_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Opp_Eligible_Program]...';


GO
CREATE TABLE [dbo].[Opp_Eligible_Program] (
    [opp_id]     INT NOT NULL,
    [program_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC, [program_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Opp_Field]...';


GO
CREATE TABLE [dbo].[Opp_Field] (
    [opp_id]   INT NOT NULL,
    [field_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC, [field_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Opp_Language_Req]...';


GO
CREATE TABLE [dbo].[Opp_Language_Req] (
    [opp_id]       INT          NOT NULL,
    [language_req] VARCHAR (50) NOT NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC, [language_req] ASC)
);


GO
PRINT N'Creating Table [dbo].[Opp_Prereq_Course]...';


GO
CREATE TABLE [dbo].[Opp_Prereq_Course] (
    [opp_id]    INT NOT NULL,
    [course_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC, [course_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Opp_Relevant_Date]...';


GO
CREATE TABLE [dbo].[Opp_Relevant_Date] (
    [opp_id]        INT  NOT NULL,
    [relevant_date] DATE NOT NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC, [relevant_date] ASC)
);


GO
PRINT N'Creating Table [dbo].[Opp_Skill]...';


GO
CREATE TABLE [dbo].[Opp_Skill] (
    [opp_id]   INT NOT NULL,
    [skill_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC, [skill_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Opportunity]...';


GO
CREATE TABLE [dbo].[Opportunity] (
    [opp_id]            INT            IDENTITY (1, 1) NOT NULL,
    [title]             VARCHAR (200)  NOT NULL,
    [description]       VARCHAR (1000) NULL,
    [type]              VARCHAR (50)   NULL,
    [status]            VARCHAR (30)   NOT NULL,
    [app_open_date]     DATE           NOT NULL,
    [app_close_date]    DATE           NOT NULL,
    [capacity]          INT            NULL,
    [location_mode]     VARCHAR (100)  NULL,
    [agreement_id]      INT            NULL,
    [offered_by_rep_id] INT            NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Participation]...';


GO
CREATE TABLE [dbo].[Participation] (
    [part_id]    INT          IDENTITY (1, 1) NOT NULL,
    [status]     VARCHAR (50) NULL,
    [start_date] DATE         NULL,
    [end_date]   DATE         NULL,
    [app_id]     INT          NOT NULL,
    PRIMARY KEY CLUSTERED ([part_id] ASC),
    UNIQUE NONCLUSTERED ([app_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Partner_Department]...';


GO
CREATE TABLE [dbo].[Partner_Department] (
    [pdept_id]       INT           IDENTITY (1, 1) NOT NULL,
    [name]           VARCHAR (150) NULL,
    [description]    VARCHAR (500) NULL,
    [partner_uni_id] INT           NULL,
    PRIMARY KEY CLUSTERED ([pdept_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Partner_Professor]...';


GO
CREATE TABLE [dbo].[Partner_Professor] (
    [person_id] INT          NOT NULL,
    [title]     VARCHAR (50) NULL,
    [pdept_id]  INT          NULL,
    PRIMARY KEY CLUSTERED ([person_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Partner_Program]...';


GO
CREATE TABLE [dbo].[Partner_Program] (
    [pprog_id]     INT           IDENTITY (1, 1) NOT NULL,
    [name]         VARCHAR (150) NULL,
    [degree_level] VARCHAR (50)  NULL,
    [description]  VARCHAR (500) NULL,
    [pdept_id]     INT           NULL,
    PRIMARY KEY CLUSTERED ([pprog_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Partner_Program_Field]...';


GO
CREATE TABLE [dbo].[Partner_Program_Field] (
    [pprog_id] INT NOT NULL,
    [field_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([pprog_id] ASC, [field_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Partner_University]...';


GO
CREATE TABLE [dbo].[Partner_University] (
    [uni_id]             INT           NOT NULL,
    [partnership_status] VARCHAR (50)  NULL,
    [contact_info]       VARCHAR (300) NULL,
    PRIMARY KEY CLUSTERED ([uni_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Person]...';


GO
CREATE TABLE [dbo].[Person] (
    [person_id]       INT           IDENTITY (1, 1) NOT NULL,
    [full_name]       VARCHAR (150) NOT NULL,
    [email]           VARCHAR (150) NOT NULL,
    [phone]           VARCHAR (30)  NULL,
    [account_status]  VARCHAR (20)  NULL,
    [password]        VARCHAR (100) NULL,
    [profile_picture] VARCHAR (500) NULL,
    PRIMARY KEY CLUSTERED ([person_id] ASC),
    UNIQUE NONCLUSTERED ([email] ASC)
);


GO
PRINT N'Creating Table [dbo].[PP_Interest]...';


GO
CREATE TABLE [dbo].[PP_Interest] (
    [partner_prof_id] INT NOT NULL,
    [area_id]         INT NOT NULL,
    PRIMARY KEY CLUSTERED ([partner_prof_id] ASC, [area_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[PP_Participates]...';


GO
CREATE TABLE [dbo].[PP_Participates] (
    [partner_prof_id] INT          NOT NULL,
    [project_id]      INT          NOT NULL,
    [role]            VARCHAR (50) NULL,
    PRIMARY KEY CLUSTERED ([partner_prof_id] ASC, [project_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Prerequisite]...';


GO
CREATE TABLE [dbo].[Prerequisite] (
    [course_id]        INT NOT NULL,
    [prereq_course_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([course_id] ASC, [prereq_course_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Professor_Visit]...';


GO
CREATE TABLE [dbo].[Professor_Visit] (
    [visit_id]          INT            IDENTITY (1, 1) NOT NULL,
    [start_date]        DATE           NULL,
    [end_date]          DATE           NULL,
    [purpose]           VARCHAR (300)  NULL,
    [travel_arr]        VARCHAR (300)  NULL,
    [accommodation_arr] VARCHAR (300)  NULL,
    [status]            VARCHAR (50)   NULL,
    [follow_up_report]  VARCHAR (1000) NULL,
    [partner_prof_id]   INT            NULL,
    [host_faculty_id]   INT            NULL,
    [coordinator_id]    INT            NULL,
    [agreement_id]      INT            NULL,
    PRIMARY KEY CLUSTERED ([visit_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Program]...';


GO
CREATE TABLE [dbo].[Program] (
    [program_id]         INT           IDENTITY (1, 1) NOT NULL,
    [name]               VARCHAR (150) NULL,
    [degree_level]       VARCHAR (50)  NULL,
    [total_credit_hours] INT           NULL,
    [description]        VARCHAR (500) NULL,
    [dept_id]            INT           NULL,
    PRIMARY KEY CLUSTERED ([program_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Program_Field]...';


GO
CREATE TABLE [dbo].[Program_Field] (
    [program_id] INT NOT NULL,
    [field_id]   INT NOT NULL,
    PRIMARY KEY CLUSTERED ([program_id] ASC, [field_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Program_Participation]...';


GO
CREATE TABLE [dbo].[Program_Participation] (
    [part_id]        INT          NOT NULL,
    [payment_status] VARCHAR (50) NULL,
    [visa_status]    VARCHAR (50) NULL,
    [travel_status]  VARCHAR (50) NULL,
    PRIMARY KEY CLUSTERED ([part_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Project_Area]...';


GO
CREATE TABLE [dbo].[Project_Area] (
    [project_id] INT NOT NULL,
    [area_id]    INT NOT NULL,
    PRIMARY KEY CLUSTERED ([project_id] ASC, [area_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Project_Deadline]...';


GO
CREATE TABLE [dbo].[Project_Deadline] (
    [project_id] INT  NOT NULL,
    [deadline]   DATE NOT NULL,
    PRIMARY KEY CLUSTERED ([project_id] ASC, [deadline] ASC)
);


GO
PRINT N'Creating Table [dbo].[Project_Targets_Fund]...';


GO
CREATE TABLE [dbo].[Project_Targets_Fund] (
    [project_id] INT NOT NULL,
    [fund_id]    INT NOT NULL,
    PRIMARY KEY CLUSTERED ([project_id] ASC, [fund_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Res_Agr_Area]...';


GO
CREATE TABLE [dbo].[Res_Agr_Area] (
    [agreement_id] INT NOT NULL,
    [area_id]      INT NOT NULL,
    PRIMARY KEY CLUSTERED ([agreement_id] ASC, [area_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Research_Agreement]...';


GO
CREATE TABLE [dbo].[Research_Agreement] (
    [agreement_id]      INT           NOT NULL,
    [ip_terms]          VARCHAR (500) NULL,
    [funding_framework] VARCHAR (300) NULL,
    PRIMARY KEY CLUSTERED ([agreement_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Research_Area]...';


GO
CREATE TABLE [dbo].[Research_Area] (
    [area_id]     INT           IDENTITY (1, 1) NOT NULL,
    [name]        VARCHAR (150) NULL,
    [description] VARCHAR (500) NULL,
    [field_id]    INT           NULL,
    PRIMARY KEY CLUSTERED ([area_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Research_Output]...';


GO
CREATE TABLE [dbo].[Research_Output] (
    [output_id]  INT           IDENTITY (1, 1) NOT NULL,
    [type]       VARCHAR (50)  NULL,
    [title]      VARCHAR (200) NULL,
    [date]       DATE          NULL,
    [reference]  VARCHAR (255) NULL,
    [status]     VARCHAR (50)  NULL,
    [project_id] INT           NULL,
    PRIMARY KEY CLUSTERED ([output_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Research_Project]...';


GO
CREATE TABLE [dbo].[Research_Project] (
    [project_id]       INT            IDENTITY (1, 1) NOT NULL,
    [title]            VARCHAR (200)  NULL,
    [description]      VARCHAR (1000) NULL,
    [status]           VARCHAR (20)   NULL,
    [start_date]       DATE           NULL,
    [end_date]         DATE           NULL,
    [res_agreement_id] INT            NULL,
    PRIMARY KEY CLUSTERED ([project_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Short_Program]...';


GO
CREATE TABLE [dbo].[Short_Program] (
    [opp_id]               INT           NOT NULL,
    [duration]             VARCHAR (50)  NULL,
    [location]             VARCHAR (100) NULL,
    [hosting_arrangements] VARCHAR (300) NULL,
    [host_uni_id]          INT           NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Skill]...';


GO
CREATE TABLE [dbo].[Skill] (
    [skill_id]    INT           IDENTITY (1, 1) NOT NULL,
    [name]        VARCHAR (100) NULL,
    [category]    VARCHAR (50)  NULL,
    [description] VARCHAR (500) NULL,
    PRIMARY KEY CLUSTERED ([skill_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Student]...';


GO
CREATE TABLE [dbo].[Student] (
    [person_id]        INT            NOT NULL,
    [student_no]       VARCHAR (20)   NULL,
    [current_semester] INT            NULL,
    [gpa]              DECIMAL (3, 2) NULL,
    [language_level]   VARCHAR (30)   NULL,
    [cv]               VARCHAR (300)  NULL,
    [program_id]       INT            NULL,
    PRIMARY KEY CLUSTERED ([person_id] ASC),
    UNIQUE NONCLUSTERED ([student_no] ASC)
);


GO
PRINT N'Creating Table [dbo].[Student_Interest]...';


GO
CREATE TABLE [dbo].[Student_Interest] (
    [person_id] INT           NOT NULL,
    [interest]  VARCHAR (100) NOT NULL,
    PRIMARY KEY CLUSTERED ([person_id] ASC, [interest] ASC)
);


GO
PRINT N'Creating Table [dbo].[Student_Skill]...';


GO
CREATE TABLE [dbo].[Student_Skill] (
    [student_id] INT NOT NULL,
    [skill_id]   INT NOT NULL,
    PRIMARY KEY CLUSTERED ([student_id] ASC, [skill_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[System_Admin]...';


GO
CREATE TABLE [dbo].[System_Admin] (
    [person_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([person_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Thesis_Area]...';


GO
CREATE TABLE [dbo].[Thesis_Area] (
    [opp_id]  INT NOT NULL,
    [area_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC, [area_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Thesis_Topic]...';


GO
CREATE TABLE [dbo].[Thesis_Topic] (
    [opp_id]             INT           NOT NULL,
    [expected_outcomes]  VARCHAR (500) NULL,
    [funding_info]       VARCHAR (300) NULL,
    [travel_info]        VARCHAR (300) NULL,
    [accommodation_info] VARCHAR (300) NULL,
    [provider_id]        INT           NULL,
    [supervisor_id]      INT           NULL,
    [co_supervisor_id]   INT           NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Topic_Provider]...';


GO
CREATE TABLE [dbo].[Topic_Provider] (
    [person_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([person_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[University]...';


GO
CREATE TABLE [dbo].[University] (
    [uni_id]      INT           IDENTITY (1, 1) NOT NULL,
    [name]        VARCHAR (150) NULL,
    [country]     VARCHAR (60)  NULL,
    [city]        VARCHAR (60)  NULL,
    [description] VARCHAR (500) NULL,
    PRIMARY KEY CLUSTERED ([uni_id] ASC)
);


GO
PRINT N'Creating Table [dbo].[Visit_Outcome]...';


GO
CREATE TABLE [dbo].[Visit_Outcome] (
    [visit_id] INT           NOT NULL,
    [outcome]  VARCHAR (255) NOT NULL,
    PRIMARY KEY CLUSTERED ([visit_id] ASC, [outcome] ASC)
);


GO
PRINT N'Creating Default Constraint unnamed constraint on [dbo].[Application]...';


GO
ALTER TABLE [dbo].[Application]
    ADD DEFAULT (getdate()) FOR [app_date];


GO
PRINT N'Creating Default Constraint unnamed constraint on [dbo].[Notification]...';


GO
ALTER TABLE [dbo].[Notification]
    ADD DEFAULT (getdate()) FOR [timestamp];


GO
PRINT N'Creating Default Constraint unnamed constraint on [dbo].[Notification]...';


GO
ALTER TABLE [dbo].[Notification]
    ADD DEFAULT ('Unread') FOR [read_status];


GO
PRINT N'Creating Default Constraint unnamed constraint on [dbo].[Person]...';


GO
ALTER TABLE [dbo].[Person]
    ADD DEFAULT ('Active') FOR [account_status];


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Agenda_Item]...';


GO
ALTER TABLE [dbo].[Agenda_Item] WITH NOCHECK
    ADD FOREIGN KEY ([visit_id]) REFERENCES [dbo].[Professor_Visit] ([visit_id]) ON DELETE CASCADE;


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Application]...';


GO
ALTER TABLE [dbo].[Application] WITH NOCHECK
    ADD FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Application]...';


GO
ALTER TABLE [dbo].[Application] WITH NOCHECK
    ADD FOREIGN KEY ([student_id]) REFERENCES [dbo].[Student] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Application_Document]...';


GO
ALTER TABLE [dbo].[Application_Document] WITH NOCHECK
    ADD FOREIGN KEY ([app_id]) REFERENCES [dbo].[Application] ([app_id]) ON DELETE CASCADE;


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Company_Rep]...';


GO
ALTER TABLE [dbo].[Company_Rep] WITH NOCHECK
    ADD FOREIGN KEY ([person_id]) REFERENCES [dbo].[Person] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Completed_Course]...';


GO
ALTER TABLE [dbo].[Completed_Course] WITH NOCHECK
    ADD FOREIGN KEY ([course_id]) REFERENCES [dbo].[Course] ([course_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Completed_Course]...';


GO
ALTER TABLE [dbo].[Completed_Course] WITH NOCHECK
    ADD FOREIGN KEY ([student_id]) REFERENCES [dbo].[Student] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Conducts_Interview]...';


GO
ALTER TABLE [dbo].[Conducts_Interview] WITH NOCHECK
    ADD FOREIGN KEY ([interview_id]) REFERENCES [dbo].[Interview] ([interview_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Conducts_Interview]...';


GO
ALTER TABLE [dbo].[Conducts_Interview] WITH NOCHECK
    ADD FOREIGN KEY ([interviewer_id]) REFERENCES [dbo].[Interviewer] ([interviewer_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Cooperation_Agreement]...';


GO
ALTER TABLE [dbo].[Cooperation_Agreement] WITH NOCHECK
    ADD FOREIGN KEY ([partner_uni_id]) REFERENCES [dbo].[Partner_University] ([uni_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Cooperation_Agreement]...';


GO
ALTER TABLE [dbo].[Cooperation_Agreement] WITH NOCHECK
    ADD FOREIGN KEY ([coordinator_id]) REFERENCES [dbo].[GIU_Academic] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Course]...';


GO
ALTER TABLE [dbo].[Course] WITH NOCHECK
    ADD FOREIGN KEY ([program_id]) REFERENCES [dbo].[Program] ([program_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Course_Equivalency]...';


GO
ALTER TABLE [dbo].[Course_Equivalency] WITH NOCHECK
    ADD FOREIGN KEY ([giu_course_id]) REFERENCES [dbo].[Course] ([course_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Course_Equivalency]...';


GO
ALTER TABLE [dbo].[Course_Equivalency] WITH NOCHECK
    ADD FOREIGN KEY ([part_id]) REFERENCES [dbo].[Mobility] ([part_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Department]...';


GO
ALTER TABLE [dbo].[Department] WITH NOCHECK
    ADD FOREIGN KEY ([faculty_id]) REFERENCES [dbo].[Faculty] ([faculty_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Fund_Supports_Mobility]...';


GO
ALTER TABLE [dbo].[Fund_Supports_Mobility] WITH NOCHECK
    ADD FOREIGN KEY ([fund_id]) REFERENCES [dbo].[Funding_Opportunity] ([fund_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Fund_Supports_Mobility]...';


GO
ALTER TABLE [dbo].[Fund_Supports_Mobility] WITH NOCHECK
    ADD FOREIGN KEY ([part_id]) REFERENCES [dbo].[Mobility] ([part_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[General_MoU]...';


GO
ALTER TABLE [dbo].[General_MoU] WITH NOCHECK
    ADD FOREIGN KEY ([agreement_id]) REFERENCES [dbo].[Cooperation_Agreement] ([agreement_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[GIU]...';


GO
ALTER TABLE [dbo].[GIU] WITH NOCHECK
    ADD FOREIGN KEY ([uni_id]) REFERENCES [dbo].[University] ([uni_id]);


GO
PRINT N'Creating Foreign Key [dbo].[FK_GIU_Academic_dept_id]...';


GO
ALTER TABLE [dbo].[GIU_Academic] WITH NOCHECK
    ADD CONSTRAINT [FK_GIU_Academic_dept_id] FOREIGN KEY ([dept_id]) REFERENCES [dbo].[Department] ([dept_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[GIU_Academic]...';


GO
ALTER TABLE [dbo].[GIU_Academic] WITH NOCHECK
    ADD FOREIGN KEY ([person_id]) REFERENCES [dbo].[Person] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[GIU_Interest]...';


GO
ALTER TABLE [dbo].[GIU_Interest] WITH NOCHECK
    ADD FOREIGN KEY ([academic_id]) REFERENCES [dbo].[GIU_Academic] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[GIU_Interest]...';


GO
ALTER TABLE [dbo].[GIU_Interest] WITH NOCHECK
    ADD FOREIGN KEY ([area_id]) REFERENCES [dbo].[Research_Area] ([area_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[GIU_Participates]...';


GO
ALTER TABLE [dbo].[GIU_Participates] WITH NOCHECK
    ADD FOREIGN KEY ([project_id]) REFERENCES [dbo].[Research_Project] ([project_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[GIU_Participates]...';


GO
ALTER TABLE [dbo].[GIU_Participates] WITH NOCHECK
    ADD FOREIGN KEY ([academic_id]) REFERENCES [dbo].[GIU_Academic] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Interview]...';


GO
ALTER TABLE [dbo].[Interview] WITH NOCHECK
    ADD FOREIGN KEY ([app_id]) REFERENCES [dbo].[Application] ([app_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Interviewer]...';


GO
ALTER TABLE [dbo].[Interviewer] WITH NOCHECK
    ADD FOREIGN KEY ([person_id]) REFERENCES [dbo].[Person] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Mob_Agr_Program]...';


GO
ALTER TABLE [dbo].[Mob_Agr_Program] WITH NOCHECK
    ADD FOREIGN KEY ([agreement_id]) REFERENCES [dbo].[Mobility_Agreement] ([agreement_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Mob_Agr_Program]...';


GO
ALTER TABLE [dbo].[Mob_Agr_Program] WITH NOCHECK
    ADD FOREIGN KEY ([program_id]) REFERENCES [dbo].[Program] ([program_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Mob_Agr_Semester]...';


GO
ALTER TABLE [dbo].[Mob_Agr_Semester] WITH NOCHECK
    ADD FOREIGN KEY ([agreement_id]) REFERENCES [dbo].[Mobility_Agreement] ([agreement_id]) ON DELETE CASCADE;


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Mobility]...';


GO
ALTER TABLE [dbo].[Mobility] WITH NOCHECK
    ADD FOREIGN KEY ([part_id]) REFERENCES [dbo].[Participation] ([part_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Mobility]...';


GO
ALTER TABLE [dbo].[Mobility] WITH NOCHECK
    ADD FOREIGN KEY ([host_uni_id]) REFERENCES [dbo].[University] ([uni_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Mobility_Agreement]...';


GO
ALTER TABLE [dbo].[Mobility_Agreement] WITH NOCHECK
    ADD FOREIGN KEY ([agreement_id]) REFERENCES [dbo].[Cooperation_Agreement] ([agreement_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Mobility_Program]...';


GO
ALTER TABLE [dbo].[Mobility_Program] WITH NOCHECK
    ADD FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Mobility_Program]...';


GO
ALTER TABLE [dbo].[Mobility_Program] WITH NOCHECK
    ADD FOREIGN KEY ([host_uni_id]) REFERENCES [dbo].[University] ([uni_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Mobility_Program]...';


GO
ALTER TABLE [dbo].[Mobility_Program] WITH NOCHECK
    ADD FOREIGN KEY ([sending_uni_id]) REFERENCES [dbo].[University] ([uni_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Notification]...';


GO
ALTER TABLE [dbo].[Notification] WITH NOCHECK
    ADD FOREIGN KEY ([recipient_id]) REFERENCES [dbo].[Person] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Opp_Eligible_Program]...';


GO
ALTER TABLE [dbo].[Opp_Eligible_Program] WITH NOCHECK
    ADD FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Opp_Eligible_Program]...';


GO
ALTER TABLE [dbo].[Opp_Eligible_Program] WITH NOCHECK
    ADD FOREIGN KEY ([program_id]) REFERENCES [dbo].[Program] ([program_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Opp_Field]...';


GO
ALTER TABLE [dbo].[Opp_Field] WITH NOCHECK
    ADD FOREIGN KEY ([field_id]) REFERENCES [dbo].[Field] ([field_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Opp_Field]...';


GO
ALTER TABLE [dbo].[Opp_Field] WITH NOCHECK
    ADD FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Opp_Language_Req]...';


GO
ALTER TABLE [dbo].[Opp_Language_Req] WITH NOCHECK
    ADD FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]) ON DELETE CASCADE;


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Opp_Prereq_Course]...';


GO
ALTER TABLE [dbo].[Opp_Prereq_Course] WITH NOCHECK
    ADD FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Opp_Prereq_Course]...';


GO
ALTER TABLE [dbo].[Opp_Prereq_Course] WITH NOCHECK
    ADD FOREIGN KEY ([course_id]) REFERENCES [dbo].[Course] ([course_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Opp_Relevant_Date]...';


GO
ALTER TABLE [dbo].[Opp_Relevant_Date] WITH NOCHECK
    ADD FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]) ON DELETE CASCADE;


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Opp_Skill]...';


GO
ALTER TABLE [dbo].[Opp_Skill] WITH NOCHECK
    ADD FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Opp_Skill]...';


GO
ALTER TABLE [dbo].[Opp_Skill] WITH NOCHECK
    ADD FOREIGN KEY ([skill_id]) REFERENCES [dbo].[Skill] ([skill_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Opportunity]...';


GO
ALTER TABLE [dbo].[Opportunity] WITH NOCHECK
    ADD FOREIGN KEY ([agreement_id]) REFERENCES [dbo].[Cooperation_Agreement] ([agreement_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Opportunity]...';


GO
ALTER TABLE [dbo].[Opportunity] WITH NOCHECK
    ADD FOREIGN KEY ([offered_by_rep_id]) REFERENCES [dbo].[Company_Rep] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Participation]...';


GO
ALTER TABLE [dbo].[Participation] WITH NOCHECK
    ADD FOREIGN KEY ([app_id]) REFERENCES [dbo].[Application] ([app_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Partner_Department]...';


GO
ALTER TABLE [dbo].[Partner_Department] WITH NOCHECK
    ADD FOREIGN KEY ([partner_uni_id]) REFERENCES [dbo].[Partner_University] ([uni_id]);


GO
PRINT N'Creating Foreign Key [dbo].[FK_Partner_Professor_pdept_id]...';


GO
ALTER TABLE [dbo].[Partner_Professor] WITH NOCHECK
    ADD CONSTRAINT [FK_Partner_Professor_pdept_id] FOREIGN KEY ([pdept_id]) REFERENCES [dbo].[Partner_Department] ([pdept_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Partner_Professor]...';


GO
ALTER TABLE [dbo].[Partner_Professor] WITH NOCHECK
    ADD FOREIGN KEY ([person_id]) REFERENCES [dbo].[Person] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Partner_Program]...';


GO
ALTER TABLE [dbo].[Partner_Program] WITH NOCHECK
    ADD FOREIGN KEY ([pdept_id]) REFERENCES [dbo].[Partner_Department] ([pdept_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Partner_Program_Field]...';


GO
ALTER TABLE [dbo].[Partner_Program_Field] WITH NOCHECK
    ADD FOREIGN KEY ([field_id]) REFERENCES [dbo].[Field] ([field_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Partner_Program_Field]...';


GO
ALTER TABLE [dbo].[Partner_Program_Field] WITH NOCHECK
    ADD FOREIGN KEY ([pprog_id]) REFERENCES [dbo].[Partner_Program] ([pprog_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Partner_University]...';


GO
ALTER TABLE [dbo].[Partner_University] WITH NOCHECK
    ADD FOREIGN KEY ([uni_id]) REFERENCES [dbo].[University] ([uni_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[PP_Interest]...';


GO
ALTER TABLE [dbo].[PP_Interest] WITH NOCHECK
    ADD FOREIGN KEY ([area_id]) REFERENCES [dbo].[Research_Area] ([area_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[PP_Interest]...';


GO
ALTER TABLE [dbo].[PP_Interest] WITH NOCHECK
    ADD FOREIGN KEY ([partner_prof_id]) REFERENCES [dbo].[Partner_Professor] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[PP_Participates]...';


GO
ALTER TABLE [dbo].[PP_Participates] WITH NOCHECK
    ADD FOREIGN KEY ([project_id]) REFERENCES [dbo].[Research_Project] ([project_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[PP_Participates]...';


GO
ALTER TABLE [dbo].[PP_Participates] WITH NOCHECK
    ADD FOREIGN KEY ([partner_prof_id]) REFERENCES [dbo].[Partner_Professor] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Prerequisite]...';


GO
ALTER TABLE [dbo].[Prerequisite] WITH NOCHECK
    ADD FOREIGN KEY ([prereq_course_id]) REFERENCES [dbo].[Course] ([course_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Prerequisite]...';


GO
ALTER TABLE [dbo].[Prerequisite] WITH NOCHECK
    ADD FOREIGN KEY ([course_id]) REFERENCES [dbo].[Course] ([course_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Professor_Visit]...';


GO
ALTER TABLE [dbo].[Professor_Visit] WITH NOCHECK
    ADD FOREIGN KEY ([coordinator_id]) REFERENCES [dbo].[GIU_Academic] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Professor_Visit]...';


GO
ALTER TABLE [dbo].[Professor_Visit] WITH NOCHECK
    ADD FOREIGN KEY ([host_faculty_id]) REFERENCES [dbo].[Faculty] ([faculty_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Professor_Visit]...';


GO
ALTER TABLE [dbo].[Professor_Visit] WITH NOCHECK
    ADD FOREIGN KEY ([partner_prof_id]) REFERENCES [dbo].[Partner_Professor] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Professor_Visit]...';


GO
ALTER TABLE [dbo].[Professor_Visit] WITH NOCHECK
    ADD FOREIGN KEY ([agreement_id]) REFERENCES [dbo].[Cooperation_Agreement] ([agreement_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Program]...';


GO
ALTER TABLE [dbo].[Program] WITH NOCHECK
    ADD FOREIGN KEY ([dept_id]) REFERENCES [dbo].[Department] ([dept_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Program_Field]...';


GO
ALTER TABLE [dbo].[Program_Field] WITH NOCHECK
    ADD FOREIGN KEY ([program_id]) REFERENCES [dbo].[Program] ([program_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Program_Field]...';


GO
ALTER TABLE [dbo].[Program_Field] WITH NOCHECK
    ADD FOREIGN KEY ([field_id]) REFERENCES [dbo].[Field] ([field_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Program_Participation]...';


GO
ALTER TABLE [dbo].[Program_Participation] WITH NOCHECK
    ADD FOREIGN KEY ([part_id]) REFERENCES [dbo].[Participation] ([part_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Project_Area]...';


GO
ALTER TABLE [dbo].[Project_Area] WITH NOCHECK
    ADD FOREIGN KEY ([project_id]) REFERENCES [dbo].[Research_Project] ([project_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Project_Area]...';


GO
ALTER TABLE [dbo].[Project_Area] WITH NOCHECK
    ADD FOREIGN KEY ([area_id]) REFERENCES [dbo].[Research_Area] ([area_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Project_Deadline]...';


GO
ALTER TABLE [dbo].[Project_Deadline] WITH NOCHECK
    ADD FOREIGN KEY ([project_id]) REFERENCES [dbo].[Research_Project] ([project_id]) ON DELETE CASCADE;


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Project_Targets_Fund]...';


GO
ALTER TABLE [dbo].[Project_Targets_Fund] WITH NOCHECK
    ADD FOREIGN KEY ([project_id]) REFERENCES [dbo].[Research_Project] ([project_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Project_Targets_Fund]...';


GO
ALTER TABLE [dbo].[Project_Targets_Fund] WITH NOCHECK
    ADD FOREIGN KEY ([fund_id]) REFERENCES [dbo].[Funding_Opportunity] ([fund_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Res_Agr_Area]...';


GO
ALTER TABLE [dbo].[Res_Agr_Area] WITH NOCHECK
    ADD FOREIGN KEY ([area_id]) REFERENCES [dbo].[Research_Area] ([area_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Res_Agr_Area]...';


GO
ALTER TABLE [dbo].[Res_Agr_Area] WITH NOCHECK
    ADD FOREIGN KEY ([agreement_id]) REFERENCES [dbo].[Research_Agreement] ([agreement_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Research_Agreement]...';


GO
ALTER TABLE [dbo].[Research_Agreement] WITH NOCHECK
    ADD FOREIGN KEY ([agreement_id]) REFERENCES [dbo].[Cooperation_Agreement] ([agreement_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Research_Area]...';


GO
ALTER TABLE [dbo].[Research_Area] WITH NOCHECK
    ADD FOREIGN KEY ([field_id]) REFERENCES [dbo].[Field] ([field_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Research_Output]...';


GO
ALTER TABLE [dbo].[Research_Output] WITH NOCHECK
    ADD FOREIGN KEY ([project_id]) REFERENCES [dbo].[Research_Project] ([project_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Research_Project]...';


GO
ALTER TABLE [dbo].[Research_Project] WITH NOCHECK
    ADD FOREIGN KEY ([res_agreement_id]) REFERENCES [dbo].[Research_Agreement] ([agreement_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Short_Program]...';


GO
ALTER TABLE [dbo].[Short_Program] WITH NOCHECK
    ADD FOREIGN KEY ([host_uni_id]) REFERENCES [dbo].[University] ([uni_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Short_Program]...';


GO
ALTER TABLE [dbo].[Short_Program] WITH NOCHECK
    ADD FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Student]...';


GO
ALTER TABLE [dbo].[Student] WITH NOCHECK
    ADD FOREIGN KEY ([person_id]) REFERENCES [dbo].[Person] ([person_id]);


GO
PRINT N'Creating Foreign Key [dbo].[FK_Student_program_id]...';


GO
ALTER TABLE [dbo].[Student] WITH NOCHECK
    ADD CONSTRAINT [FK_Student_program_id] FOREIGN KEY ([program_id]) REFERENCES [dbo].[Program] ([program_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Student_Interest]...';


GO
ALTER TABLE [dbo].[Student_Interest] WITH NOCHECK
    ADD FOREIGN KEY ([person_id]) REFERENCES [dbo].[Student] ([person_id]) ON DELETE CASCADE;


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Student_Skill]...';


GO
ALTER TABLE [dbo].[Student_Skill] WITH NOCHECK
    ADD FOREIGN KEY ([student_id]) REFERENCES [dbo].[Student] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Student_Skill]...';


GO
ALTER TABLE [dbo].[Student_Skill] WITH NOCHECK
    ADD FOREIGN KEY ([skill_id]) REFERENCES [dbo].[Skill] ([skill_id]);


GO
PRINT N'Creating Foreign Key [dbo].[FK_System_Admin_Person]...';


GO
ALTER TABLE [dbo].[System_Admin] WITH NOCHECK
    ADD CONSTRAINT [FK_System_Admin_Person] FOREIGN KEY ([person_id]) REFERENCES [dbo].[Person] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Thesis_Area]...';


GO
ALTER TABLE [dbo].[Thesis_Area] WITH NOCHECK
    ADD FOREIGN KEY ([area_id]) REFERENCES [dbo].[Research_Area] ([area_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Thesis_Area]...';


GO
ALTER TABLE [dbo].[Thesis_Area] WITH NOCHECK
    ADD FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Thesis_Topic] ([opp_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Thesis_Topic]...';


GO
ALTER TABLE [dbo].[Thesis_Topic] WITH NOCHECK
    ADD FOREIGN KEY ([supervisor_id]) REFERENCES [dbo].[GIU_Academic] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Thesis_Topic]...';


GO
ALTER TABLE [dbo].[Thesis_Topic] WITH NOCHECK
    ADD FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Thesis_Topic]...';


GO
ALTER TABLE [dbo].[Thesis_Topic] WITH NOCHECK
    ADD FOREIGN KEY ([co_supervisor_id]) REFERENCES [dbo].[Partner_Professor] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Thesis_Topic]...';


GO
ALTER TABLE [dbo].[Thesis_Topic] WITH NOCHECK
    ADD FOREIGN KEY ([provider_id]) REFERENCES [dbo].[Topic_Provider] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Topic_Provider]...';


GO
ALTER TABLE [dbo].[Topic_Provider] WITH NOCHECK
    ADD FOREIGN KEY ([person_id]) REFERENCES [dbo].[Person] ([person_id]);


GO
PRINT N'Creating Foreign Key unnamed constraint on [dbo].[Visit_Outcome]...';


GO
ALTER TABLE [dbo].[Visit_Outcome] WITH NOCHECK
    ADD FOREIGN KEY ([visit_id]) REFERENCES [dbo].[Professor_Visit] ([visit_id]) ON DELETE CASCADE;


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Application]...';


GO
ALTER TABLE [dbo].[Application] WITH NOCHECK
    ADD CHECK ([decision_date]>=[app_date]);


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Cooperation_Agreement]...';


GO
ALTER TABLE [dbo].[Cooperation_Agreement] WITH NOCHECK
    ADD CHECK ([end_date]>=[start_date]);


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Course]...';


GO
ALTER TABLE [dbo].[Course] WITH NOCHECK
    ADD CHECK ([credit_hours]>(0));


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Funding_Opportunity]...';


GO
ALTER TABLE [dbo].[Funding_Opportunity] WITH NOCHECK
    ADD CHECK ([amount]>=(0));


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Mobility_Agreement]...';


GO
ALTER TABLE [dbo].[Mobility_Agreement] WITH NOCHECK
    ADD CHECK ([seat_quota]>=(0));


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Mobility_Program]...';


GO
ALTER TABLE [dbo].[Mobility_Program] WITH NOCHECK
    ADD CHECK ([sending_uni_id]<>[host_uni_id]);


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Notification]...';


GO
ALTER TABLE [dbo].[Notification] WITH NOCHECK
    ADD CHECK ([read_status]='Unread' OR [read_status]='Read');


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Notification]...';


GO
ALTER TABLE [dbo].[Notification] WITH NOCHECK
    ADD CHECK ([urgency]='High' OR [urgency]='Medium' OR [urgency]='Low');


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Opportunity]...';


GO
ALTER TABLE [dbo].[Opportunity] WITH NOCHECK
    ADD CHECK ([app_close_date]>=[app_open_date]);


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Opportunity]...';


GO
ALTER TABLE [dbo].[Opportunity] WITH NOCHECK
    ADD CHECK ([capacity]>(0));


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Participation]...';


GO
ALTER TABLE [dbo].[Participation] WITH NOCHECK
    ADD CHECK ([end_date]>=[start_date]);


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Person]...';


GO
ALTER TABLE [dbo].[Person] WITH NOCHECK
    ADD CHECK ([account_status]='Suspended' OR [account_status]='Inactive' OR [account_status]='Active');


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Prerequisite]...';


GO
ALTER TABLE [dbo].[Prerequisite] WITH NOCHECK
    ADD CHECK ([course_id]<>[prereq_course_id]);


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Professor_Visit]...';


GO
ALTER TABLE [dbo].[Professor_Visit] WITH NOCHECK
    ADD CHECK ([end_date]>=[start_date]);


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Research_Project]...';


GO
ALTER TABLE [dbo].[Research_Project] WITH NOCHECK
    ADD CHECK ([end_date]>=[start_date]);


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Student]...';


GO
ALTER TABLE [dbo].[Student] WITH NOCHECK
    ADD CHECK ([current_semester]>=(1));


GO
PRINT N'Creating Check Constraint unnamed constraint on [dbo].[Student]...';


GO
ALTER TABLE [dbo].[Student] WITH NOCHECK
    ADD CHECK ([gpa]>=(0) AND [gpa]<=(5));


GO
PRINT N'Creating Function [dbo].[CheckEligibility]...';


GO


CREATE FUNCTION CheckEligibility (@student_id int, @opp_id int)
RETURNS bit
AS
BEGIN
    DECLARE @is_eligible bit = 1;
    DECLARE @student_program int;
    SELECT @student_program = program_id FROM Student WHERE person_id = @student_id;

    IF NOT EXISTS (
    SELECT 1 FROM Opp_Eligible_Program
    WHERE opp_id = @opp_id AND program_id = @student_program
    )
    BEGIN
        SET @is_eligible = 0;
    END

    IF EXISTS (
    SELECT course_id FROM Opp_Prereq_Course WHERE opp_id = @opp_id
    EXCEPT
    SELECT course_id FROM Completed_Course WHERE student_id = @student_id
    )
    BEGIN
        SET @is_eligible = 0;
    END


    IF EXISTS (
    SELECT skill_id FROM Opp_Skill WHERE opp_id = @opp_id
    EXCEPT
    SELECT skill_id FROM Student_Skill WHERE student_id = @student_id
    )
    BEGIN
        SET @is_eligible = 0;
    END

    RETURN @is_eligible;

END;
GO
PRINT N'Creating Function [dbo].[GetAgreementSeatUsage]...';


GO

CREATE FUNCTION GetAgreementSeatUsage(@agreement_id int)
RETURNS decimal(5,2)
AS
BEGIN
    DECLARE @quota int;
    DECLARE @used int;
    DECLARE @usage decimal(5,2);

    SELECT @quota = seat_quota 
    FROM Mobility_Agreement 
    WHERE agreement_id = @agreement_id;

    IF @quota IS NULL OR @quota = 0
        RETURN 0.00;

    SELECT @used = COUNT(A.app_id)
    FROM Opportunity O
    JOIN Application A ON O.opp_id = A.opp_id
    WHERE O.agreement_id = @agreement_id AND A.status = 'Accepted';

    SET @usage = (@used*100.00) / @quota;
    
    RETURN @usage;
END;
GO
PRINT N'Creating Function [dbo].[GetRemainingCapacity]...';


GO

CREATE FUNCTION GetRemainingCapacity (@opp_id INT)
RETURNS  INT
AS
BEGIN
      DECLARE @capacity INT;
     DECLARE @accepted  INT ;
    
    SELECT @capacity = capacity  FROM Opportunity WHERE opp_id   = @opp_id;
    
    SELECT @accepted = COUNT(*) FROM Application 
    WHERE opp_id = @opp_id AND status = 'Accepted';
    
    RETURN @capacity - @accepted;
END;
GO
PRINT N'Creating Function [dbo].[GetSkillMatch]...';


GO

CREATE FUNCTION GetSkillMatch (@student_id int, @opp_id int)
RETURNS decimal(5,2)
AS
BEGIN

    DECLARE @TotalRequired DECIMAL(5,2);
    DECLARE @StudentHas DECIMAL(5,2);
    DECLARE @MatchPercentage DECIMAL(5,2);

    SELECT @TotalRequired = COUNT(skill_id)
    FROM Opp_Skill
    WHERE opp_id = @opp_id;

    SELECT @StudentHas = COUNT(OS.skill_id)
    FROM Opp_Skill OS
    INNER JOIN Student_Skill SS ON OS.skill_id = SS.skill_id
    WHERE OS.opp_id = @opp_id AND SS.student_id = @student_id;

    IF @TotalRequired = 0
        SET @MatchPercentage = 0.00;
    ELSE
        SET @MatchPercentage = (@StudentHas / @TotalRequired) * 100.00;

    RETURN @MatchPercentage;

END;
GO
PRINT N'Creating Function [dbo].[GetTransferredCredits]...';


GO
CREATE FUNCTION GetTransferredCredits (@part_id INT)
RETURNS DECIMAL(5,1)
AS
BEGIN
    DECLARE @total DECIMAL(5,1);
    
    SELECT @total = SUM(transferred_credits)
    FROM Course_Equivalency
    WHERE part_id = @part_id AND approval_status = 'Approved';
    
    IF @total IS NULL
        SET @total = 0;
        
    RETURN @total;
END;
GO
PRINT N'Creating Function [dbo].[GetUnreadCount]...';


GO

CREATE FUNCTION GetUnreadCount
(
    @recipient_id INT
)
RETURNS INT
AS
BEGIN
    DECLARE @count INT;

    SELECT @count = COUNT(*)
    FROM Notification
    WHERE recipient_id = @recipient_id
      AND read_status = 'Unread';

    RETURN @count;
END;
GO
PRINT N'Creating Function [dbo].[HasAcceptedThesis]...';


GO

CREATE FUNCTION HasAcceptedThesis (@student_id INT)
RETURNS BIT
AS
BEGIN
    DECLARE @result BIT;

    IF EXISTS (SELECT *
               FROM Application a
               INNER JOIN Thesis_Topic tp ON a.opp_id = tp.opp_id
               WHERE a.student_id = @student_id AND a.status = 'Accepted')
        SET @result = 1;
    ELSE
        SET @result = 0;

    RETURN @result;
END;
GO
PRINT N'Creating Function [dbo].[BrowseFunding]...';


GO

CREATE FUNCTION BrowseFunding
(
    @type VARCHAR(30)
)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647)
        fund_id,
        name,
        agency,
        type,
        amount,
        deadline,
        eligibility_conditions,
        status
    FROM Funding_Opportunity
    WHERE type = @type
      AND status = 'Open'
    ORDER BY deadline
    
);
GO
PRINT N'Creating Function [dbo].[BrowseOpenOpportunities]...';


GO

CREATE FUNCTION dbo.BrowseOpenOpportunities (@type varchar(30))
RETURNS TABLE
AS
RETURN
(
    -- opp_id added so the web app can navigate to details/apply (corrected missing output).
    -- @type IS NULL returns all OPEN opportunity types (student browse).
    -- @type = '__ALL__' returns all opportunities regardless of status/type (management listing; corrected extension).
    SELECT o.opp_id, o.title, o.location_mode, o.type, o.status, o.app_open_date, o.app_close_date,
           o.capacity - (SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id AND a.status = 'Accepted') AS remaining_capacity
    FROM Opportunity o
    WHERE
        (@type = '__ALL__')
        OR ((@type IS NULL OR o.type = @type) AND o.status = 'Open')
);
GO
PRINT N'Creating Function [dbo].[FindCoSupervisors]...';


GO

CREATE FUNCTION FindCoSupervisors (@opp_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647) P.full_name AS PartnerProfessor, COUNT(TA.area_id) AS SharedAreasCount
    FROM Thesis_Area TA
    INNER JOIN PP_Interest PPI on TA.area_id = PPI.area_id
    INNER JOIN Partner_Professor PP ON PPI.partner_prof_id = PP.person_id
    INNER JOIN Person P ON PP.person_id = P.person_id
    WHERE TA.opp_id = @opp_id
    GROUP BY PP.person_id, P.full_name
    ORDER BY SharedAreasCount DESC
);
GO
PRINT N'Creating Function [dbo].[FindGIUCollaborators]...';


GO

CREATE FUNCTION FindGIUCollaborators (@partner_prof_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT
        P.full_name AS GIUAcademic,
        D.[name] AS Department,
        COUNT(GA_RA.area_id) AS SharedResearchAreas
    FROM PP_Interest PP_RA
    INNER JOIN GIU_Interest GA_RA ON PP_RA.area_id = GA_RA.area_id
    INNER JOIN GIU_Academic GA ON GA_RA.academic_id = GA.person_id
    INNER JOIN Person P ON GA.person_id = P.person_id
    INNER JOIN Department D ON GA.dept_id = D.dept_id
    WHERE PP_RA.partner_prof_id = @partner_prof_id
    GROUP BY GA.person_id, P.full_name, D.name
);
GO
PRINT N'Creating Function [dbo].[FindPartnerCollaborators]...';


GO


CREATE FUNCTION FindPartnerCollaborators (@academic_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT P.full_name AS PartnerProfessor, U.name AS PartnerUniversity, COUNT(GI.area_id) AS SharedResearchAreas
    FROM GIU_Interest GI
    INNER JOIN PP_Interest PPI ON GI.area_id = PPI.area_id
    INNER JOIN Partner_Professor PP ON PPI.partner_prof_id = PP.person_id
    INNER JOIN Person P ON PP.person_id = P.person_id
    INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id
    INNER JOIN University U ON PD.partner_uni_id = U.uni_id
    WHERE GI.academic_id = @academic_id
    GROUP BY PP.person_id, P.full_name, U.name
);
GO
PRINT N'Creating Function [dbo].[GetApplicationStatsByType]...';


GO

CREATE FUNCTION GetApplicationStatsByType ()
RETURNS TABLE
AS
RETURN
(
    SELECT 
        o.type AS opportunity_type,
        (SELECT COUNT(*) FROM Application a INNER JOIN Opportunity opp ON a.opp_id = opp.opp_id WHERE opp.type = o.type AND a.status = 'Pending') AS pending_applications,
        (SELECT COUNT(*) FROM Application a INNER JOIN Opportunity opp ON a.opp_id = opp.opp_id WHERE opp.type = o.type AND a.status = 'Accepted') AS accepted_applications,
        (SELECT COUNT(*) FROM Application a INNER JOIN Opportunity opp ON a.opp_id = opp.opp_id WHERE opp.type = o.type AND a.status = 'Rejected') AS rejected_applications
    FROM Opportunity o
    GROUP BY o.type
);
GO
PRINT N'Creating Function [dbo].[GetExpiringAgreements]...';


GO

-- Check Before Submission
CREATE FUNCTION GetExpiringAgreements(@days_ahead int)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        CA.title AS Agreement,
        U.name AS PartnerUniversity,
        CASE 
            WHEN MA.agreement_id IS NOT NULL THEN 'Mobility'
            WHEN RA.agreement_id IS NOT NULL THEN 'Research'
            WHEN GM.agreement_id IS NOT NULL THEN 'General MoU'
        END AS Type,
        CA.end_date AS EndDate,
        DATEDIFF(day, GETDATE(), CA.end_date) AS DaysRemaining
    FROM Cooperation_Agreement CA
    JOIN University U ON CA.partner_uni_id = U.uni_id
    LEFT JOIN Mobility_Agreement MA ON CA.agreement_id = MA.agreement_id
    LEFT JOIN Research_Agreement RA ON CA.agreement_id = RA.agreement_id
    LEFT JOIN General_MoU GM ON CA.agreement_id = GM.agreement_id
    WHERE DATEDIFF(day, GETDATE(), CA.end_date) BETWEEN 0 AND @days_ahead
);
GO
PRINT N'Creating Function [dbo].[GetFacultyDashboard]...';


GO


CREATE FUNCTION GetFacultyDashboard(@faculty_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        (SELECT COUNT(S.person_id) FROM Student S INNER JOIN Program P ON S.program_id = P.program_id INNER JOIN Department D ON P.dept_id = D.dept_id WHERE D.faculty_id = @faculty_id) AS NumberOfStudents,
        
        (SELECT COUNT(A.app_id) FROM Application A INNER JOIN Student S ON A.student_id = S.person_id INNER JOIN Program P ON S.program_id = P.program_id INNER JOIN Department D ON P.dept_id = D.dept_id WHERE D.faculty_id = @faculty_id) AS NumberOfApplications,
        
        (SELECT COUNT(A.app_id) FROM Application A INNER JOIN Student S ON A.student_id = S.person_id INNER JOIN Program P ON S.program_id = P.program_id INNER JOIN Department D ON P.dept_id = D.dept_id WHERE D.faculty_id = @faculty_id AND A.status = 'Accepted') AS AcceptedApplications,
        
        (SELECT COUNT(Part.part_id) FROM Participation Part INNER JOIN Application A ON Part.app_id = A.app_id INNER JOIN Student S ON A.student_id = S.person_id INNER JOIN Program P ON S.program_id = P.program_id INNER JOIN Department D ON P.dept_id = D.dept_id WHERE D.faculty_id = @faculty_id AND Part.status = 'Active') AS ActiveParticipations,
        
        (SELECT COUNT(V.visit_id) FROM Professor_Visit V WHERE V.host_faculty_id = @faculty_id) AS ProfessorVisits,
        
        (SELECT COUNT(DISTINCT RP.project_id) FROM Research_Project RP INNER JOIN GIU_Participates GP ON RP.project_id = GP.project_id INNER JOIN GIU_Academic GA ON GP.academic_id = GA.person_id INNER JOIN Department D ON GA.dept_id = D.dept_id WHERE D.faculty_id = @faculty_id) AS ResearchProjects
);
GO
PRINT N'Creating Function [dbo].[GetMobilityTrend]...';


GO



CREATE FUNCTION GetMobilityTrend()
RETURNS TABLE
AS
RETURN
(
    SELECT
        Y1.MobilityYear AS [Year],
        Y1.MobilitiesCount AS NumberOfMobilities,

        ISNULL(
            Y1.MobilitiesCount - Y2.MobilitiesCount,
            Y1.MobilitiesCount
        ) AS ChangeFromPreviousYear

    FROM
    (
        SELECT
            YEAR(P.start_date) AS MobilityYear,
            COUNT(M.part_id) AS MobilitiesCount
        FROM Participation P
        INNER JOIN Mobility M
            ON P.part_id = M.part_id
        GROUP BY YEAR(P.start_date)
    ) Y1

    LEFT JOIN
    (
        SELECT
            YEAR(P.start_date) AS MobilityYear,
            COUNT(M.part_id) AS MobilitiesCount
        FROM Participation P
        INNER JOIN Mobility M
            ON P.part_id = M.part_id
        GROUP BY YEAR(P.start_date)
    ) Y2
        ON Y1.MobilityYear = Y2.MobilityYear + 1
);
GO
PRINT N'Creating Function [dbo].[GetMyProjectDeadlines]...';


GO

CREATE FUNCTION GetMyProjectDeadlines (@academic_id int, @days_ahead int)
RETURNS TABLE
AS
RETURN
(
   SELECT R.title AS project,
   P.deadline as deadline,
   DATEDIFF(day, GETDATE(), P.deadline) AS days_remaining

   FROM Research_Project R
   INNER JOIN GIU_Participates G ON R.project_id = G.project_id
   INNER JOIN Project_Deadline P ON P.project_id = G.project_id
   WHERE G.academic_id = @academic_id
   AND DATEDIFF(day, GETDATE(), P.deadline) BETWEEN 0 AND @days_ahead
);
GO
PRINT N'Creating Function [dbo].[GetOpportunityFillRates]...';


GO

CREATE FUNCTION GetOpportunityFillRates ()
RETURNS TABLE
AS
RETURN
(
    SELECT 
        o.opp_id AS opportunity,
        o.type,
        o.capacity,
        (SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id AND a.status = 'Accepted') AS accepted_applications,
        ((SELECT COUNT(*) FROM Application a WHERE a.opp_id = o.opp_id AND a.status = 'Accepted') * 100.0 / NULLIF(o.capacity, 0)) AS fill_percentage
    FROM Opportunity o
    WHERE o.status = 'Open'
);
GO
PRINT N'Creating Function [dbo].[GetPartnerDashboard]...';


GO

CREATE FUNCTION GetPartnerDashboard()
RETURNS TABLE
AS
RETURN
(
    SELECT 
        U.name AS PartnerUniversity,
        (SELECT COUNT(*) FROM Cooperation_Agreement CA WHERE CA.partner_uni_id = PU.uni_id AND CA.status = 'Active') AS ActiveAgreements,
        
        (SELECT COUNT(*) FROM Opportunity O INNER JOIN Cooperation_Agreement CA ON O.agreement_id = CA.agreement_id WHERE CA.partner_uni_id = PU.uni_id) AS Opportunities,
        
        (SELECT COUNT(A.app_id) FROM Application A INNER JOIN Opportunity O ON A.opp_id = O.opp_id INNER JOIN Cooperation_Agreement CA ON O.agreement_id = CA.agreement_id WHERE CA.partner_uni_id = PU.uni_id AND A.status = 'Accepted') AS AcceptedStudents,
        
        (SELECT COUNT(*) FROM Professor_Visit V INNER JOIN Partner_Professor PP ON V.partner_prof_id = PP.person_id INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id WHERE PD.partner_uni_id = PU.uni_id) AS Visits,
        
        (SELECT COUNT(*) FROM Research_Project RP INNER JOIN Research_Agreement RA ON RP.res_agreement_id = RA.agreement_id INNER JOIN Cooperation_Agreement CA ON RA.agreement_id = CA.agreement_id WHERE CA.partner_uni_id = PU.uni_id) AS ResearchProjects
    FROM Partner_University PU
   INNER JOIN University U ON PU.uni_id = U.uni_id
);
GO
PRINT N'Creating Function [dbo].[GetTopPartners]...';


GO

CREATE FUNCTION GetTopPartners(@top_n int)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (@top_n)
        U.name AS PartnerUniversity,
        COUNT(A.app_id) AS AcceptedStudents
    FROM Partner_University PU
    INNER JOIN University U ON PU.uni_id = U.uni_id
    INNER JOIN Cooperation_Agreement CA ON PU.uni_id = CA.partner_uni_id
    INNER JOIN Opportunity O ON CA.agreement_id = O.agreement_id
    INNER JOIN Application A ON O.opp_id = A.opp_id
    WHERE A.status = 'Accepted'
    GROUP BY U.name
    ORDER BY AcceptedStudents DESC
);
GO
PRINT N'Creating Function [dbo].[GetUserStatsByRole]...';


GO

CREATE FUNCTION GetUserStatsByRole()
RETURNS TABLE
AS
RETURN
(
    SELECT 
        RoleName AS Role, 
        COUNT(person_id) AS NumberOfPersons,
        SUM(CASE WHEN account_status = 'Active' THEN 1 
        ELSE 0 
        END) AS ActiveAccounts
    FROM (
        SELECT 'Student' AS RoleName, P.person_id, P.account_status FROM Person P INNER JOIN Student S ON P.person_id = S.person_id
        UNION ALL

        SELECT 'GIU Academic', P.person_id , P.account_status FROM Person P INNER JOIN GIU_Academic G ON P.person_id = G.person_id
        UNION ALL
        SELECT 'Partner Professor', P.person_id, P.account_status FROM Person P INNER JOIN Partner_Professor PP ON P.person_id = PP.person_id
        UNION ALL
        SELECT 'Company Representative' , P.person_id, P.account_status FROM Person P INNER JOIN Company_Rep CR ON P.person_id = CR.person_id
        UNION ALL
        SELECT 'Interviewer', P.person_id , P.account_status FROM Person P INNER JOIN Interviewer I ON P.person_id = I.person_id
        UNION ALL
        SELECT 'Topic Provider'  , P.person_id, P.account_status FROM Person P INNER JOIN Topic_Provider TP ON P.person_id = TP.person_id
    ) AS UserRoles
    GROUP BY RoleName
);
GO
PRINT N'Creating Function [dbo].[RankPartnersByActivity]...';


GO

CREATE FUNCTION RankPartnersByActivity()
RETURNS TABLE
AS
RETURN
(
    SELECT
        U.name AS PartnerUniversity,
        A.TotalActivities,
        RANK() OVER (ORDER BY A.TotalActivities DESC) AS ActivityRank
    FROM Partner_University PU
    INNER JOIN University U ON PU.uni_id = U.uni_id
    CROSS APPLY
    (
        SELECT
            (SELECT COUNT(*) FROM Cooperation_Agreement CA
             WHERE CA.partner_uni_id = PU.uni_id)
            +
            (SELECT COUNT(*) FROM Opportunity O
             INNER JOIN Cooperation_Agreement CA ON O.agreement_id = CA.agreement_id
             WHERE CA.partner_uni_id = PU.uni_id)
            +
            (SELECT COUNT(*) FROM Professor_Visit V
             INNER JOIN Partner_Professor PP ON V.partner_prof_id = PP.person_id
             INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id
             WHERE PD.partner_uni_id = PU.uni_id)
            +
            (SELECT COUNT(*) FROM Research_Project RP
             INNER JOIN Research_Agreement RA ON RP.res_agreement_id = RA.agreement_id
             INNER JOIN Cooperation_Agreement CA ON RA.agreement_id = CA.agreement_id
             WHERE CA.partner_uni_id = PU.uni_id)
            AS TotalActivities
    ) A
);
GO
PRINT N'Creating Function [dbo].[RecommendThesisTopics]...';


GO



CREATE FUNCTION RecommendThesisTopics
(
    @student_id INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647)
        tp.opp_id,
        o.title,

        (
            SELECT COUNT(DISTINCT ra.field_id)
            FROM Thesis_Area ta
            INNER JOIN Research_Area ra
                ON ta.area_id = ra.area_id
            INNER JOIN Program_Field pf
                ON ra.field_id = pf.field_id
            INNER JOIN Student s
                ON pf.program_id = s.program_id
            WHERE ta.opp_id = o.opp_id
              AND s.person_id = @student_id
        )
        +
        (
            SELECT COUNT(*)
            FROM Opp_Skill os
            INNER JOIN Student_Skill ss
                ON os.skill_id = ss.skill_id
            WHERE os.opp_id = o.opp_id
              AND ss.student_id = @student_id
        ) AS match_score

    FROM Opportunity o
    INNER JOIN Thesis_Topic tp
        ON o.opp_id = tp.opp_id

    WHERE o.status = 'Open'

    ORDER BY match_score DESC
    
);
GO
PRINT N'Creating Function [dbo].[ViewCoSupervisedTopics]...';


GO

CREATE FUNCTION ViewCoSupervisedTopics (@co_supervisor_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT O.title AS topic, P1.full_name AS GIU_supervisor, P2.full_name AS accepted_student
    FROM Thesis_Topic TT INNER JOIN Opportunity O ON TT.opp_id = O.opp_id
    INNER JOIN Person P1 ON TT.supervisor_id = P1.person_id
    LEFT JOIN Application A ON TT.opp_id = A.opp_id AND A.[status] = 'Accepted'
    LEFT JOIN Person P2 ON A.student_id = P2.person_id
    WHERE TT.co_supervisor_id = @co_supervisor_id
);
GO
PRINT N'Creating Function [dbo].[ViewEligibleOpportunities]...';


GO

CREATE FUNCTION ViewEligibleOpportunities (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.*
    FROM Opportunity o
    WHERE o.status = 'Open'
      AND o.opp_id IN (SELECT opp_id
                       FROM Opp_Eligible_Program
                       WHERE program_id = (SELECT program_id
                                           FROM Student
                                           WHERE person_id = @student_id))
      AND o.opp_id NOT IN (SELECT opp_id
                           FROM Opp_Prereq_Course
                           WHERE course_id NOT IN (SELECT course_id
                                                   FROM Completed_Course
                                                   WHERE student_id = @student_id))
      AND o.opp_id NOT IN (SELECT opp_id
                           FROM Opp_Skill
                           WHERE skill_id NOT IN (SELECT skill_id
                                                  FROM Student_Skill
                                                  WHERE student_id = @student_id))
);
GO
PRINT N'Creating Function [dbo].[ViewMissingRequirements]...';


GO

CREATE FUNCTION ViewMissingRequirements (@student_id INT, @opp_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT
        opc.opp_id,
        opc.course_id AS requirement_id,
        'Course' AS requirement_type
    FROM Opp_Prereq_Course opc
    LEFT JOIN Completed_Course cc
        ON opc.course_id = cc.course_id
        AND cc.student_id = @student_id
    WHERE opc.opp_id = @opp_id
      AND cc.course_id IS NULL

    UNION ALL

    SELECT
        os.opp_id,
        os.skill_id AS requirement_id,
        'Skill' AS requirement_type
    FROM Opp_Skill os
    LEFT JOIN Student_Skill ss
        ON os.skill_id = ss.skill_id
        AND ss.student_id = @student_id
    WHERE os.opp_id = @opp_id
      AND ss.skill_id IS NULL
);
GO
PRINT N'Creating Function [dbo].[ViewMyApplications]...';


GO

CREATE FUNCTION dbo.ViewMyApplications (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    -- opp_id added (corrected missing output) so the web app can link/check applications by opportunity.
    SELECT a.app_id, a.opp_id, o.title, o.type, a.app_date, a.status, a.decision_date,
           (SELECT MIN(DATEADD(second,
                               DATEDIFF(second, CAST('00:00:00' AS time), COALESCE(i.[time], CAST('00:00:00' AS time))),
                               CAST(i.[date] AS datetime)))
            FROM Interview i
            WHERE i.app_id = a.app_id
              AND DATEADD(second,
                          DATEDIFF(second, CAST('00:00:00' AS time), COALESCE(i.[time], CAST('00:00:00' AS time))),
                          CAST(i.[date] AS datetime)) >= GETDATE()) AS next_interview
    FROM Application a
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
);
GO
PRINT N'Creating Function [dbo].[ViewMyCoordinatedVisits]...';


GO


CREATE FUNCTION dbo.ViewMyCoordinatedVisits (@coordinator_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT
        PV.visit_id,
        P.full_name AS visiting_professor,
        PV.start_date,
        PV.end_date,
        PV.[status] AS [Status],
        (SELECT COUNT(seq_no) FROM dbo.Agenda_Item WHERE visit_id = PV.visit_id) AS NumberOfAgendaItems
    FROM dbo.Person P
    INNER JOIN dbo.Professor_Visit PV ON PV.partner_prof_id = P.person_id
    WHERE PV.coordinator_id = @coordinator_id
);
GO
PRINT N'Creating Function [dbo].[ViewMyCourseEquivalencies]...';


GO


CREATE FUNCTION ViewMyCourseEquivalencies
(
    @student_id INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        CE.host_course_title AS HostCourse,
        CE.host_credits AS HostCredits,
        C.title AS GIUCourse,
        CE.transferred_credits AS TransferredCredits,
        CE.approval_status AS ApprovalStatus
    FROM Application A
    INNER JOIN Participation P
        ON A.app_id = P.app_id
    INNER JOIN Mobility M
        ON P.part_id = M.part_id
    INNER JOIN Course_Equivalency CE
        ON M.part_id = CE.part_id
    INNER JOIN Course C
        ON CE.giu_course_id = C.course_id
    WHERE A.student_id = @student_id
);
GO
PRINT N'Creating Function [dbo].[ViewMyFields]...';


GO

CREATE FUNCTION ViewMyFields (@person_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT f.name, f.description
    FROM Student
    Inner Join Program_Field ON Student.program_id = Program_Field.program_id
    Inner Join Field f ON Program_Field.field_id = f.field_id
    WHERE Student.person_id = @person_id
);
GO
PRINT N'Creating Function [dbo].[ViewMyInterviews]...';


GO

CREATE FUNCTION ViewMyInterviews (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.title, i.[date], i.[time], i.location_mode, i.outcome
    FROM Interview i INNER JOIN Application a ON i.app_id = a.app_id
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
);
GO
PRINT N'Creating Function [dbo].[ViewMyNotifications]...';


GO

CREATE FUNCTION ViewMyNotifications
(
    @recipient_id INT,
    @unread_only BIT
)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647)
        notif_id,
        [message],
        [timestamp],
        category,
        urgency,
        read_status
    FROM Notification
    WHERE recipient_id = @recipient_id
      AND (@unread_only = 0 OR read_status = 'Unread')
    ORDER BY [timestamp]
    
);
GO
PRINT N'Creating Function [dbo].[ViewMyParticipations]...';


GO

CREATE FUNCTION ViewMyParticipations (@student_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT o.title, p.start_date, p.end_date, p.status, 'Mobility' AS type
    FROM Mobility m INNER JOIN Participation p ON m.part_id = p.part_id
    INNER JOIN Application a ON p.app_id = a.app_id
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
    UNION ALL
    SELECT o.title, p.start_date, p.end_date, p.status, 'Short Program' AS type
    FROM Program_Participation pp INNER JOIN Participation p ON pp.part_id = p.part_id
    INNER JOIN Application a ON p.app_id = a.app_id
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
    UNION ALL
    SELECT o.title, p.start_date, p.end_date, p.status, 'Thesis' AS type
    FROM Participation p
    INNER JOIN Application a ON p.app_id = a.app_id
    INNER JOIN Opportunity o ON a.opp_id = o.opp_id
    WHERE a.student_id = @student_id
      AND o.type = 'Thesis'
      AND NOT EXISTS (SELECT 1 FROM Mobility m WHERE m.part_id = p.part_id)
      AND NOT EXISTS (SELECT 1 FROM Program_Participation pp WHERE pp.part_id = p.part_id)
);
GO
PRINT N'Creating Function [dbo].[ViewMyPlacements]...';


GO


CREATE FUNCTION ViewMyPlacements (@offered_by_rep_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT O.title AS opportunity, O.[status] AS [Status], O.capacity AS Capacity,
    (SELECT COUNT(app_id) FROM Application WHERE opp_id = O.opp_id) AS applications,
    (SELECT COUNT(app_id) FROM Application WHERE opp_id = O.opp_id AND [status] = 'Accepted') AS accepted_students

    FROM Opportunity O

    WHERE O.offered_by_rep_id = @offered_by_rep_id
);
GO
PRINT N'Creating Function [dbo].[ViewMyProfile]...';


GO


CREATE FUNCTION ViewMyProfile (@person_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT Person.person_id, Person.full_name, Person.email, Person.phone, Person.account_status,
           Student.student_no, Student.current_semester, Student.gpa, Student.language_level, Student.cv,
           Program.name AS program, Department.name AS department, Faculty.name AS faculty
    FROM Person
    INNER JOIN Student ON Person.person_id = Student.person_id
    LEFT JOIN Program ON Student.program_id = Program.program_id
    LEFT JOIN Department ON Program.dept_id = Department.dept_id
    LEFT JOIN Faculty ON Department.faculty_id = Faculty.faculty_id
    WHERE Person.person_id = @person_id
);
GO
PRINT N'Creating Function [dbo].[ViewMyResearchProjects]...';


GO


CREATE FUNCTION ViewMyResearchProjects (@partner_prof_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT RP.title AS project, RP_PP.[role] AS my_role, RP.[status] AS project_status, RA.[name] AS research_area,
    (SELECT COUNT(output_id) FROM Research_Output WHERE project_id = RP.project_id) AS number_of_outputs

    FROM Research_Project RP
    INNER JOIN PP_Participates RP_PP ON RP.project_id = RP_PP.project_id
    LEFT JOIN Project_Area RP_RA ON RP.project_id = RP_RA.project_id
    LEFT JOIN Research_Area RA ON RP_RA.area_id = RA.area_id
    WHERE RP_PP.partner_prof_id = @partner_prof_id
);
GO
PRINT N'Creating Function [dbo].[ViewMySubmittedTopics]...';


GO

CREATE FUNCTION dbo.ViewMySubmittedTopics (@provider_id int)
RETURNS TABLE
AS
RETURN
(
    -- opp_id added (corrected missing output) so the web app can navigate/manage the topic.
    SELECT O.opp_id, O.title AS topic, O.[status] AS [status], P1.full_name AS supervisor, P2.full_name AS co_supervisor,
    (SELECT COUNT(app_id) FROM Application WHERE opp_id = TT.opp_id) AS applications,
    (SELECT COUNT(app_id) FROM Application WHERE opp_id = TT.opp_id AND [status] = 'Accepted') AS accepted_students

    FROM Thesis_Topic TT INNER JOIN Opportunity O ON TT.opp_id = O.opp_id
    LEFT JOIN Person P1 ON TT.supervisor_id = P1.person_id
    LEFT JOIN Person P2 ON TT.co_supervisor_id = P2.person_id
    WHERE TT.provider_id = @provider_id
);
GO
PRINT N'Creating Function [dbo].[ViewMyUniversityPrograms]...';


GO


CREATE FUNCTION ViewMyUniversityPrograms(@partner_prof_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT PD2.[name] AS department, PP.[name] AS program, PP.degree_level AS degree_level, F.name AS fields
    FROM Partner_Professor PProf
    INNER JOIN Partner_Department PD ON PProf.pdept_id = PD.pdept_id
    INNER JOIN Partner_Department PD2 ON PD.partner_uni_id = PD2.partner_uni_id
    INNER JOIN Partner_Program PP ON PD2.pdept_id = PP.pdept_id
    LEFT JOIN Partner_Program_Field PPF ON PP.pprog_id = PPF.pprog_id
    LEFT JOIN Field F ON PPF.field_id = F.field_id
    WHERE PProf.person_id = @partner_prof_id
);
GO
PRINT N'Creating Function [dbo].[ViewOpportunityApplications]...';


GO
CREATE FUNCTION ViewOpportunityApplications (@opp_id INT)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        a.app_id AS application,
        p.full_name AS student_name,
        COALESCE(prog.name, 'No program') AS program,
        s.gpa,
        a.app_date AS application_date,
        a.status,
        (SELECT COUNT(*) FROM Application_Document d WHERE d.app_id = a.app_id) AS uploaded_documents
    FROM Application a
    INNER JOIN Student s ON a.student_id = s.person_id
    INNER JOIN Person p ON s.person_id = p.person_id
    LEFT JOIN Program prog ON s.program_id = prog.program_id
    WHERE a.opp_id = @opp_id
);
GO
PRINT N'Creating Function [dbo].[ViewOpportunityDetails]...';


GO


CREATE FUNCTION ViewOpportunityDetails (@opp_id INT)
RETURNS TABLE
AS
RETURN
(
    -- NOTE: field_name / program_name / prerequisite_course / skill_name / language_req
    -- are comma-separated lists (via STRING_AGG), not single values. The previous version
    -- LEFT JOINed five independent one-to-many tables directly onto Opportunity, which
    -- cross-multiplied them (e.g. 3 eligible programs x 2 skills = 6 duplicate rows for a
    -- single opportunity, with false pairings between unrelated attributes). Aggregating
    -- each list in its own correlated subquery keeps this to one row per opportunity.
    SELECT o.*,
           sp.duration AS short_duration,
           sp.location AS short_location,
           sp.hosting_arrangements,
           sp.host_uni_id AS short_host_uni_id,
           mp.mobility_type,
           mp.duration AS mobility_duration,
           mp.sending_uni_id,
           mp.host_uni_id AS mobility_host_uni_id,
           tp.expected_outcomes,
           tp.funding_info,
           tp.travel_info,
           tp.accommodation_info,
           tp.provider_id,
           tp.supervisor_id,
           tp.co_supervisor_id,
           (SELECT STRING_AGG(f.name, ', ') FROM Opp_Field ofl JOIN Field f ON ofl.field_id = f.field_id WHERE ofl.opp_id = o.opp_id) AS field_name,
           (SELECT STRING_AGG(p.name, ', ') FROM Opp_Eligible_Program oep JOIN Program p ON oep.program_id = p.program_id WHERE oep.opp_id = o.opp_id) AS program_name,
           (SELECT STRING_AGG(c.title, ', ') FROM Opp_Prereq_Course opc JOIN Course c ON opc.course_id = c.course_id WHERE opc.opp_id = o.opp_id) AS prerequisite_course,
           (SELECT STRING_AGG(s.name, ', ') FROM Opp_Skill os JOIN Skill s ON os.skill_id = s.skill_id WHERE os.opp_id = o.opp_id) AS skill_name,
           (SELECT STRING_AGG(olr.language_req, ', ') FROM Opp_Language_Req olr WHERE olr.opp_id = o.opp_id) AS language_req
    FROM Opportunity o
    LEFT JOIN Short_Program sp ON o.opp_id = sp.opp_id
    LEFT JOIN Mobility_Program mp ON o.opp_id = mp.opp_id
    LEFT JOIN Thesis_Topic tp ON o.opp_id = tp.opp_id
    WHERE o.opp_id = @opp_id
);
GO
PRINT N'Creating Function [dbo].[ViewPartnerHistory]...';


GO

-- 9) View the complete cooperation history with a partner university
CREATE FUNCTION ViewPartnerHistory(@partner_uni_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        'Agreement' AS Type, CA.title AS Title, CA.start_date AS StartDate, CA.end_date AS EndDate, CA.status AS Status
    FROM Cooperation_Agreement CA WHERE CA.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT 
        'Opportunity', O.title, O.app_open_date, O.app_close_date, O.status
    FROM Opportunity O INNER JOIN Cooperation_Agreement CA ON O.agreement_id = CA.agreement_id
    WHERE CA.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT 
        'Professor Visit', V.purpose, V.start_date, V.end_date, V.status
    FROM Professor_Visit V 
    INNER JOIN Partner_Professor PP ON V.partner_prof_id = PP.person_id
    INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id
    WHERE PD.partner_uni_id = @partner_uni_id
    UNION ALL
    SELECT 
        'Research Project', RP.title, RP.start_date, RP.end_date, RP.status
    FROM Research_Project RP 
    INNER JOIN Research_Agreement RA ON RP.res_agreement_id = RA.agreement_id
    INNER JOIN Cooperation_Agreement CA ON RA.agreement_id = CA.agreement_id
    WHERE CA.partner_uni_id = @partner_uni_id
);
GO
PRINT N'Creating Function [dbo].[ViewPersonInfo]...';


GO

CREATE FUNCTION dbo.ViewPersonInfo(
    @person_id int
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        P.person_id,
        P.full_name,
        P.email,
        P.phone,
        P.account_status,
        P.profile_picture,
        
        CASE
            WHEN SA.person_id IS NOT NULL THEN 'System Admin'
            WHEN S.person_id IS NOT NULL THEN 'Student'
            WHEN GA.person_id IS NOT NULL THEN 'GIU Academic'
            WHEN PP.person_id IS NOT NULL THEN 'Partner Professor'
            WHEN CR.person_id IS NOT NULL THEN 'Company Representative'
            WHEN I.person_id IS NOT NULL THEN 'Interviewer'
            WHEN TP.person_id IS NOT NULL THEN 'Topic Provider'
            ELSE 'Unknown'
        END AS person_role,

        S.student_no,
        S.current_semester,
        S.gpa,
        S.language_level,
        S.program_id,

        GA.academic_rank,
        GA.dept_id,

        PP.title,
        PP.pdept_id,

        CR.company_name,
        CR.sector,
        CR.position,
        CR.location,

        I.interviewer_id,
        I.role AS interviewer_role,

        TP.person_id AS topic_provider_id

    FROM Person P
    LEFT JOIN System_Admin SA
        ON P.person_id = SA.person_id
    LEFT JOIN Student S
        ON P.person_id = S.person_id
    LEFT JOIN GIU_Academic GA
        ON P.person_id = GA.person_id
    LEFT JOIN Partner_Professor PP
        ON P.person_id = PP.person_id
    LEFT JOIN Company_Rep CR
        ON P.person_id = CR.person_id
    LEFT JOIN Interviewer I
        ON P.person_id = I.person_id
    LEFT JOIN Topic_Provider TP
        ON P.person_id = TP.person_id

    WHERE P.person_id = @person_id
);
GO
PRINT N'Creating Function [dbo].[ViewPlacementApplicants]...';


GO


CREATE FUNCTION ViewPlacementApplicants (@opp_id int, @offered_by_rep_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT P.full_name AS applicant, Pr.[name] AS program, S.gpa, Sk.[name] AS skill, A.[status] AS application_status
    FROM Application A
    INNER JOIN Opportunity O ON A.opp_id = O.opp_id
    INNER JOIN Student S ON A.student_id = S.person_id
    INNER JOIN Person P ON S.person_id = P.person_id
    INNER JOIN Program Pr ON S.program_id = Pr.program_id
    LEFT JOIN Student_Skill SS ON S.person_id = SS.student_id
    LEFT JOIN Skill Sk ON SS.skill_id = Sk.skill_id
    WHERE A.opp_id = @opp_id AND O.offered_by_rep_id = @offered_by_rep_id
);
GO
PRINT N'Creating Function [dbo].[ViewProjectOutputs]...';


GO


CREATE FUNCTION ViewProjectOutputs (@project_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647)
    output_id,[type],title,[date],reference,[status],project_id
    FROM Research_Output
    WHERE project_id = @project_id
    ORDER BY [date]
    
);
GO
PRINT N'Creating Function [dbo].[ViewSupervisedTopics]...';


GO

CREATE FUNCTION ViewSupervisedTopics (@supervisor_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT O.title AS Topic,P.full_name AS Co_Supervisor, O.capacity AS Capacity,
    (SELECT COUNT(app_id) FROM Application A WHERE A.opp_id = O.opp_id) AS NumberOfApplications,
    (SELECT COUNT(app_id) FROM Application A WHERE A.opp_id = O.opp_id AND A.status = 'Accepted') AS AcceptedStudents

    FROM Thesis_Topic TT
    INNER JOIN Opportunity O ON TT.opp_id = O.opp_id
    LEFT JOIN Person P ON TT.co_supervisor_id = P.person_id
    WHERE TT.supervisor_id = @supervisor_id
);
GO
PRINT N'Creating Function [dbo].[ViewTopicApplicants]...';


GO


CREATE FUNCTION ViewTopicApplicants (@opp_id int)
RETURNS TABLE
AS
RETURN (
    SELECT P.full_name AS Applicant, PR.name AS Program, S.gpa AS gpa, S.language_level AS LanguageLevel, A.status AS ApplicationStatus,
    (SELECT COUNT(OS.skill_id) FROM Opp_Skill OS INNER JOIN Student_Skill SS ON OS.skill_id = SS.skill_id
    WHERE OS.opp_id = @opp_id AND SS.student_id = S.person_id) AS MatchedSkills

    FROM Person P
    INNER JOIN Student S ON P.person_id = S.person_id
    INNER JOIN Application A ON A.student_id = S.person_id
    INNER JOIN Program PR ON PR.program_id = S.program_id
    WHERE A.opp_id = @opp_id
);
GO
PRINT N'Creating Function [dbo].[ViewTopicsWithoutCoSupervisor]...';


GO


CREATE FUNCTION ViewTopicsWithoutCoSupervisor ()
RETURNS TABLE
AS
RETURN
(
    SELECT  O.title AS topic, Provider.full_name AS provider, Supervisor.full_name AS supervisor, RA.[name] AS research_area
    FROM Thesis_Topic TT
    INNER JOIN Opportunity O ON TT.opp_id = O.opp_id
    LEFT JOIN Person Provider ON TT.provider_id = Provider.person_id
    LEFT JOIN Person Supervisor ON TT.supervisor_id = Supervisor.person_id
    LEFT JOIN Thesis_Area TA ON TT.opp_id = TA.opp_id
    LEFT JOIN Research_Area RA ON TA.area_id = RA.area_id
    WHERE TT.co_supervisor_id IS NULL
);
GO
PRINT N'Creating Function [dbo].[ViewVisitAgenda]...';


GO

CREATE FUNCTION ViewVisitAgenda (@visit_id int)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP (2147483647) *
    FROM Agenda_Item
    WHERE visit_id = @visit_id
    ORDER BY seq_no
    
);
GO
PRINT N'Creating Function [dbo].[ViewVisitsInPeriod]...';


GO

CREATE FUNCTION ViewVisitsInPeriod(@start_date date, @end_date date)
RETURNS TABLE
AS
RETURN
(
    SELECT 
        P.full_name AS Professor,
        U.name AS University,
        F.name AS HostFaculty,
        V.start_date,
        V.end_date,
        V.status,
        (SELECT COUNT(*) FROM Agenda_Item AI WHERE AI.visit_id = V.visit_id) AS NumberOfAgendaItems
    FROM Professor_Visit V
    INNER JOIN Person P ON V.partner_prof_id = P.person_id
    INNER JOIN Partner_Professor PP ON V.partner_prof_id = PP.person_id
    INNER JOIN Partner_Department PD ON PP.pdept_id = PD.pdept_id
    INNER JOIN University U ON PD.partner_uni_id = U.uni_id
    INNER JOIN Faculty F ON V.host_faculty_id = F.faculty_id
    WHERE V.start_date >= @start_date AND V.end_date <= @end_date
);
GO
PRINT N'Creating Procedure [dbo].[AcceptCoSupervision]...';


GO

CREATE PROCEDURE AcceptCoSupervision
    @opp_id int, @co_supervisor_id int
AS
BEGIN
    UPDATE Thesis_Topic
    SET co_supervisor_id = @co_supervisor_id
    WHERE opp_id = @opp_id;
    PRINT 'Accepted co-supervision successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[AddAgendaItem]...';


GO

CREATE PROCEDURE dbo.AddAgendaItem (
    @visit_id int,
    @activity_type varchar(30),
    @title varchar(200),
    @date_time datetime,
    @location varchar(100),
    @audience varchar(100)
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @v_start date, @v_end date;
    SELECT @v_start = start_date, @v_end = end_date
    FROM dbo.Professor_Visit
    WHERE visit_id = @visit_id;

    IF @v_start IS NULL
        THROW 50003, 'Visit not found. Verify the visit ID and try again.', 1;

    IF CAST(@date_time AS DATE) < @v_start OR CAST(@date_time AS DATE) > @v_end
        THROW 50003, 'Activity date must fall between the visit start and end dates. Adjust the date and time to match the visit window.', 1;

    DECLARE @seq_no int;
    SELECT @seq_no = ISNULL(MAX(seq_no), 0) + 1 FROM dbo.Agenda_Item WHERE visit_id = @visit_id;

    INSERT INTO dbo.Agenda_Item (visit_id, seq_no, activity_type, title, date_time, location, audience)
    VALUES (@visit_id, @seq_no, @activity_type, @title, @date_time, @location, @audience);
END;
GO
PRINT N'Creating Procedure [dbo].[AddAgreementProgram]...';


GO

CREATE PROCEDURE AddAgreementProgram(@agreement_id int, @program_id int)
AS
BEGIN
    INSERT INTO Mob_Agr_Program (agreement_id, program_id)
     VALUES (@agreement_id, @program_id);
    PRINT 'Program added to agreement successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[AddAgreementResearchArea]...';


GO

CREATE PROCEDURE AddAgreementResearchArea(@agreement_id int,@area_id int)
AS
BEGIN
    INSERT INTO Res_Agr_Area (agreement_id, area_id)
    VALUES (@agreement_id, @area_id);
    PRINT 'Research area added to agreement successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[AddAgreementSemester]...';


GO

CREATE PROCEDURE AddAgreementSemester (@agreement_id int, @semester varchar(30))
AS
BEGIN
    INSERT INTO Mob_Agr_Semester (agreement_id, semester)
    VALUES (@agreement_id, @semester);
    PRINT 'Semester added to agreement successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[AddCompanyRep]...';


GO

CREATE PROCEDURE dbo.AddCompanyRep(
    @full_name varchar(150),
    @email varchar(150),
    @phone varchar(30),
    @company_name varchar(150),
    @sector varchar(100),
    @position varchar(100),
    @location varchar(100),
    @password varchar(100) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF EXISTS (SELECT 1 FROM dbo.Person WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'An account with this email already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    DECLARE @person_id int;
    DECLARE @salt varchar(32);

    IF @password IS NOT NULL
        SET @salt = CONVERT(VARCHAR(32), CRYPT_GEN_RANDOM(16), 2);

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO [dbo].[Person](full_name, email, phone, account_status, [password])
        VALUES (@full_name, @email, @phone, 'Active',
                CASE
                    WHEN @password IS NULL THEN NULL
                    ELSE @salt + '$' + CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', @salt + @password), 2)
                END);
        SET @person_id = SCOPE_IDENTITY();

        INSERT INTO Company_Rep(person_id, company_name, sector, position, location)
        VALUES (@person_id, @company_name, @sector, @position, @location);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SELECT CAST(0 AS bit) AS Success,
               'The company representative account could not be created. Please check the details and try again.' AS Message,
               CAST(NULL AS int) AS PersonId;
        RETURN;
    END CATCH

    SELECT CAST(1 AS bit) AS Success, 'Company representative account created successfully.' AS Message, @person_id AS PersonId;
END;
GO
PRINT N'Creating Procedure [dbo].[AddCompletedCourse]...';


GO

CREATE PROCEDURE AddCompletedCourse
    @student_id int,
    @course_id int
AS
BEGIN
    IF @student_id IS NULL OR @course_id IS NULL
        THROW 50003, 'Student and course are required.', 1;

    IF NOT EXISTS (SELECT 1 FROM Student WHERE person_id = @student_id)
        THROW 50004, 'No student record was found for that person.', 1;

    IF NOT EXISTS (SELECT 1 FROM Course WHERE course_id = @course_id)
        THROW 50003, 'The selected course does not exist.', 1;

    IF EXISTS (SELECT 1 FROM Completed_Course WHERE student_id = @student_id AND course_id = @course_id)
        THROW 50002, 'This course is already recorded as completed.', 1;

    INSERT INTO Completed_Course (student_id, course_id) VALUES (@student_id, @course_id);
PRINT 'Completed course added successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[AddCourse]...';


GO
CREATE PROCEDURE AddCourse(@code varchar(20),
    @title varchar(150),
    @credit_hours int,
    @level int,
    @program_id int)
AS
BEGIN
    SET XACT_ABORT ON;

    -- Every field is required: a course must have a code, a title and belong to a program.
    IF @code IS NULL OR LTRIM(RTRIM(@code)) = ''
       OR @title IS NULL OR LTRIM(RTRIM(@title)) = ''
       OR @credit_hours IS NULL OR @level IS NULL OR @program_id IS NULL
        THROW 50003, 'Code, title, credit hours, level and program are required.', 1;

    -- The table has no CHECK on level or an upper bound on credit hours, so they are enforced here.
    IF @credit_hours NOT BETWEEN 1 AND 30
        THROW 50003, 'Credit hours must be between 1 and 30.', 1;

    IF @level NOT BETWEEN 1 AND 10
        THROW 50003, 'Level must be between 1 and 10.', 1;

    IF NOT EXISTS (SELECT 1 FROM Program WHERE program_id = @program_id)
        THROW 50003, 'The selected program does not exist.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- The UNIQUE constraint on Course.code remains the final protection. This locked
        -- check turns the normal duplicate case into a clear, custom error.
        IF EXISTS (SELECT 1 FROM Course WITH (UPDLOCK, HOLDLOCK) WHERE code = @code)
            THROW 50002, 'A course with that code already exists.', 1;

        INSERT INTO Course (code, title, credit_hours, level, program_id)
        VALUES (@code, @title, @credit_hours, @level, @program_id);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        -- A concurrent insert can still reach the unique constraint; translate that
        -- duplicate-key error into the same user-facing message.
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 50002, 'A course with that code already exists.', 1;

        THROW;
    END CATCH

    PRINT'Course added successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[AddDepartment]...';


GO
CREATE PROCEDURE AddDepartment(@name varchar(150), @description varchar(500),
@faculty_id int)
AS
BEGIN
   
    INSERT INTO Department (name, description, faculty_id)
    VALUES (@name, @description, @faculty_id);
    PRINT 'Department Created';
end;
GO
PRINT N'Creating Procedure [dbo].[AddEligibleProgram]...';


GO

CREATE PROCEDURE AddEligibleProgram
    @opp_id INT,
    @program_id INT
AS
BEGIN
    INSERT INTO Opp_Eligible_Program (opp_id, program_id)
    VALUES (@opp_id, @program_id);
    
    SELECT 'Confirmation: Eligible program added successfully' AS Message;
END;
GO
PRINT N'Creating Procedure [dbo].[AddFaculty]...';


GO
CREATE PROCEDURE AddFaculty(@name varchar(150), @description varchar(500))
AS
BEGIN
    Insert INTO Faculty(name,description) VALUES (@name,@description);
    PRINT 'Faculty Added';
END;
GO
PRINT N'Creating Procedure [dbo].[AddField]...';


GO


CREATE PROCEDURE AddField(@name varchar(100),
    @description varchar(500))
AS
BEGIN
    
    INSERT INTO Field (name, description)
    VALUES (@name, @description);
    
   
    PRINT 'Field added successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[AddGIUAcademic]...';


GO

CREATE PROCEDURE dbo.AddGIUAcademic(
    @full_name varchar(150),
    @email varchar(150),
    @phone varchar(30),
    @academic_rank varchar(50),
    @dept_id int,
    @password varchar(100) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF EXISTS (SELECT 1 FROM dbo.Person WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'An account with this email already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    IF @dept_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Department WHERE dept_id = @dept_id)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'The selected department does not exist.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    DECLARE @person_id int;
    DECLARE @salt varchar(32);

    IF @password IS NOT NULL
        SET @salt = CONVERT(VARCHAR(32), CRYPT_GEN_RANDOM(16), 2);

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO [dbo].[Person](full_name, email, phone, account_status, [password])
        VALUES (@full_name, @email, @phone, 'Active',
                CASE
                    WHEN @password IS NULL THEN NULL
                    ELSE @salt + '$' + CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', @salt + @password), 2)
                END);
        SET @person_id = SCOPE_IDENTITY();

        INSERT INTO GIU_Academic(person_id, academic_rank, dept_id)
        VALUES (@person_id, @academic_rank, @dept_id);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SELECT CAST(0 AS bit) AS Success,
               'The GIU academic account could not be created. Please check the details and try again.' AS Message,
               CAST(NULL AS int) AS PersonId;
        RETURN;
    END CATCH

    SELECT CAST(1 AS bit) AS Success, 'GIU academic account created successfully.' AS Message, @person_id AS PersonId;
END;
GO
PRINT N'Creating Procedure [dbo].[AddGIUParticipant]...';


GO

CREATE PROCEDURE AddGIUParticipant
     @academic_id int,
     @project_id int,
     @role varchar(50)
AS
BEGIN
    INSERT INTO GIU_Participates (academic_id, project_id, role)
    VALUES (@academic_id,@project_id,@role)

    PRINT 'GIU Participant is Added Successfully';

END;
GO
PRINT N'Creating Procedure [dbo].[AddInterest]...';


GO

CREATE PROCEDURE AddInterest
    @person_id int,
    @interest varchar(100)
AS
BEGIN
INSERT INTO Student_Interest (person_id, interest) VALUES (@person_id, @interest);
PRINT 'Interest added successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[AddLanguageRequirement]...';


GO

CREATE PROCEDURE  AddLanguageRequirement
    @opp_id INT,
    @language_req VARCHAR(50)
AS
BEGIN
     INSERT INTO  Opp_Language_Req (opp_id,  language_req)
      VALUES (@opp_id, @language_req);
    
    SELECT 'Language requirement added successfully' AS Message ;

END;
GO
PRINT N'Creating Procedure [dbo].[AddMySkill]...';


GO

CREATE PROCEDURE AddMySkill
    @student_id int,
    @skill_id int
AS
BEGIN
    IF @student_id IS NULL OR @skill_id IS NULL
        THROW 50003, 'Student and skill are required.', 1;

    IF NOT EXISTS (SELECT 1 FROM Student WHERE person_id = @student_id)
        THROW 50004, 'No student record was found for that person.', 1;

    IF NOT EXISTS (SELECT 1 FROM Skill WHERE skill_id = @skill_id)
        THROW 50003, 'The selected skill does not exist.', 1;

    IF EXISTS (SELECT 1 FROM Student_Skill WHERE student_id = @student_id AND skill_id = @skill_id)
        THROW 50002, 'This skill is already recorded for the student.', 1;

    INSERT INTO Student_Skill (student_id, skill_id) VALUES (@student_id, @skill_id);
PRINT 'Skill added successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[AddOpportunityField]...';


GO

CREATE PROCEDURE AddOpportunityField
    @opp_id INT,
    @field_id INT
AS
BEGIN
    INSERT INTO Opp_Field (opp_id, field_id)
    VALUES (@opp_id, @field_id);
    
    SELECT 'Confirmation: Field added successfully' AS Message;
END;
GO
PRINT N'Creating Procedure [dbo].[AddOpportunityPrerequisite]...';


GO
CREATE PROCEDURE AddOpportunityPrerequisite
    @opp_id INT,
    @course_id INT

AS
BEGIN
    INSERT INTO Opp_Prereq_Course (opp_id, course_id)
    VALUES (@opp_id, @course_id);
    

    SELECT 'Prerequisite course added successfully' AS Message;
END;
GO
PRINT N'Creating Procedure [dbo].[AddPartnerDepartment]...';


GO

CREATE PROCEDURE AddPartnerDepartment
    (@name varchar(150),
    @description varchar(500),
    @partner_uni_id int)
AS
BEGIN
   
    INSERT INTO Partner_Department (name, description, partner_uni_id)
    VALUES (@name, @description, @partner_uni_id);
    
   PRINT 'Partner Department added successfully.' ;
END;
GO
PRINT N'Creating Procedure [dbo].[AddPartnerProfessor]...';


GO

CREATE PROCEDURE dbo.AddPartnerProfessor(
    @full_name varchar(150),
    @email varchar(150),
    @phone varchar(30),
    @title varchar(50),
    @pdept_id int,
    @password varchar(100) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF EXISTS (SELECT 1 FROM dbo.Person WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'An account with this email already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    IF @pdept_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Partner_Department WHERE pdept_id = @pdept_id)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'The selected partner department does not exist.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    DECLARE @person_id int;
    DECLARE @salt varchar(32);

    IF @password IS NOT NULL
        SET @salt = CONVERT(VARCHAR(32), CRYPT_GEN_RANDOM(16), 2);

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO [dbo].[Person](full_name, email, phone, account_status, [password])
        VALUES (@full_name, @email, @phone, 'Active',
                CASE
                    WHEN @password IS NULL THEN NULL
                    ELSE @salt + '$' + CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', @salt + @password), 2)
                END);
        SET @person_id = SCOPE_IDENTITY();

        INSERT INTO Partner_Professor(person_id, title, pdept_id)
        VALUES (@person_id, @title, @pdept_id);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SELECT CAST(0 AS bit) AS Success,
               'The partner professor account could not be created. Please check the details and try again.' AS Message,
               CAST(NULL AS int) AS PersonId;
        RETURN;
    END CATCH

    SELECT CAST(1 AS bit) AS Success, 'Partner professor account created successfully.' AS Message, @person_id AS PersonId;
END;
GO
PRINT N'Creating Procedure [dbo].[AddPartnerProgram]...';


GO

CREATE PROCEDURE AddPartnerProgram
   ( @name varchar(150),
    @degree_level varchar(30),
    @description varchar(500),
    @pdept_id int,
    @field_id int)
AS
BEGIN
    DECLARE @pprog_id int;
    
    INSERT INTO Partner_Program (name, degree_level, description, pdept_id)
    VALUES (@name, @degree_level, @description, @pdept_id);
    
    SET @pprog_id = SCOPE_IDENTITY();
    
    INSERT INTO Partner_Program_Field (pprog_id, field_id)
    VALUES (@pprog_id, @field_id);
    
   PRINT 'Partner Program added and classified successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[AddPartnerUniversity]...';


GO
CREATE PROCEDURE AddPartnerUniversity
    (@name varchar(150),
    @country varchar(60),
    @city varchar(60),
    @description varchar(500),
    @partnership_status varchar(30),
    @contact_info varchar(300))
AS
BEGIN
    SET XACT_ABORT ON;

    DECLARE @uni_id int;

    IF @name IS NULL OR LTRIM(RTRIM(@name)) = '' OR @country IS NULL OR LTRIM(RTRIM(@country)) = ''
       OR @city IS NULL OR LTRIM(RTRIM(@city)) = ''
        THROW 50003, 'University name, country and city are required.', 1;

    -- The table has no CHECK on the status, so it is enforced here.
    IF @partnership_status IS NULL OR @partnership_status NOT IN ('Active', 'Pending', 'Inactive')
        THROW 50003, 'Partnership status is not allowed.', 1;

    -- Both inserts succeed together or neither is kept.
    BEGIN TRY
        BEGIN TRANSACTION;

        -- The table has no UNIQUE constraint, so the duplicate check is locked and done here.
        IF EXISTS (SELECT 1 FROM University WITH (UPDLOCK, HOLDLOCK) WHERE name = @name AND country = @country)
            THROW 50002, 'A university with that name already exists in that country.', 1;

        INSERT INTO University (name, country, city, description)
        VALUES (@name, @country, @city, @description);

        SET @uni_id = SCOPE_IDENTITY();

        INSERT INTO Partner_University (uni_id, partnership_status, contact_info)
        VALUES (@uni_id, @partnership_status, @contact_info);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH

    PRINT 'Partner University added successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[AddPrerequisite]...';


GO

CREATE PROCEDURE AddPrerequisite(@course_id int,
    @prereq_course_id int)
AS
BEGIN
    INSERT INTO Prerequisite (course_id, prereq_course_id)
    VALUES (@course_id, @prereq_course_id);
    
    PRINT 'Prerequisite added successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[AddProgram]...';


GO
CREATE PROCEDURE AddProgram
    @name varchar(150),
    @degree_level varchar(30),
    @total_credit_hours int,
    @description varchar(500),
    @dept_id int
AS
BEGIN
    SET XACT_ABORT ON;

    -- Value rules (the table has no CHECK constraints, so they are enforced here).
    IF @name IS NULL OR LTRIM(RTRIM(@name)) = '' OR @dept_id IS NULL
        THROW 50003, 'Program name and department are required.', 1;

    IF @degree_level IS NULL OR @degree_level NOT IN ('Bachelor', 'Master', 'PhD')
       OR @total_credit_hours IS NULL OR @total_credit_hours NOT BETWEEN 1 AND 1000
        THROW 50003, 'Degree level or credit hours are not allowed.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS (SELECT 1 FROM Department WHERE dept_id = @dept_id)
            THROW 50003, 'The selected department does not exist.', 1;

        -- The table has no UNIQUE constraint, so the duplicate check is locked and done here.
        IF EXISTS (SELECT 1 FROM Program WITH (UPDLOCK, HOLDLOCK) WHERE name = @name AND dept_id = @dept_id)
            THROW 50002, 'This department already has a program with that name.', 1;

        INSERT INTO Program (name, degree_level, total_credit_hours, description, dept_id)
        VALUES (@name, @degree_level, @total_credit_hours, @description, @dept_id);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH

    PRINT 'Program Created';
END;
GO
PRINT N'Creating Procedure [dbo].[AddProjectArea]...';


GO


CREATE PROCEDURE AddProjectArea
    @project_id int,
    @area_id int

AS
BEGIN
    INSERT INTO Project_Area (project_id, area_id)
    VALUES (@project_id,@area_id)

    PRINT 'Research Area is Added Successfully';

END;
GO
PRINT N'Creating Procedure [dbo].[AddProjectDeadline]...';


GO


CREATE PROCEDURE AddProjectDeadline
    @project_id int,
    @deadline date

AS
BEGIN

    INSERT INTO Project_Deadline (project_id, deadline)
    VALUES (@project_id, @deadline)

    PRINT 'Project Deadline is Added Successfully';

END;
GO
PRINT N'Creating Procedure [dbo].[AddRelevantDate]...';


GO

CREATE PROCEDURE  AddRelevantDate
     @opp_id INT, 
    @relevant_date DATE
AS
BEGIN
    INSERT  INTO Opp_Relevant_Date    (opp_id, relevant_date)
    VALUES (@opp_id, @relevant_date);
    
    SELECT 'Relevant date added successfully' AS Message;
END;
GO
PRINT N'Creating Procedure [dbo].[AddRequiredSkill]...';


GO

CREATE PROCEDURE AddRequiredSkill
    @opp_id INT,
    @skill_id INT
AS
BEGIN

    INSERT  INTO Opp_Skill  (opp_id, skill_id)
    VALUES (@opp_id, @skill_id) ;
    
    SELECT ' Required skill added successfully' AS Message;
END;
GO
PRINT N'Creating Procedure [dbo].[AddResearchArea]...';


GO

CREATE PROCEDURE AddResearchArea (@name varchar(150),@description varchar(500),@field_id int)
AS
BEGIN
    
    INSERT INTO Research_Area (name, description, field_id)
    VALUES (@name, @description, @field_id);
    PRINT 'Research Area added successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[AddSkill]...';


GO

CREATE PROCEDURE AddSkill(@name varchar(100),@category varchar(50),@description varchar(500))
AS
BEGIN
    
    SET XACT_ABORT ON;

    IF @name IS NULL OR LTRIM(RTRIM(@name)) = ''
        THROW 50003, 'Skill name is required.', 1;

    BEGIN TRANSACTION;

    -- The table has no UNIQUE constraint on name, so the duplicate check is locked and done here.
    IF EXISTS (SELECT 1 FROM Skill WITH (UPDLOCK, HOLDLOCK) WHERE name = @name)
        THROW 50002, 'A skill with that name already exists.', 1;

    INSERT INTO Skill (name, category, description)
    VALUES (@name, @category, @description);

    COMMIT TRANSACTION;

    PRINT 'Skill added successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[AddStudent]...';


GO
CREATE PROCEDURE dbo.AddStudent(
    @full_name varchar(150),
    @email varchar(150),
    @phone varchar(30),
    @student_no varchar(20),
    @current_semester int,
    @gpa decimal(3,2),
    @language_level varchar(30),
    @cv varchar(300),
    @program_id int,
    @password varchar(100) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF EXISTS (SELECT 1 FROM dbo.Person WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'An account with this email already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    -- Keep the academic fields consistent with the student profile form.
    IF @language_level IS NOT NULL AND @language_level NOT IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Language level must be A1, A2, B1, B2, C1 or C2 (or left not set).' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    -- Match the semester rule already enforced by dbo.UpdateStudentProfile.
    IF @current_semester IS NOT NULL AND @current_semester NOT BETWEEN 1 AND 20
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Current semester must be between 1 and 20 (or left not set).' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    -- The table has a CHECK, but validate here so the caller gets an actionable message.
    IF @gpa IS NOT NULL AND @gpa NOT BETWEEN 0 AND 5
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'GPA must be between 0 and 5 (or left not set).' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    IF @program_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.Program WHERE program_id = @program_id)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'The selected program does not exist.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    IF @student_no IS NOT NULL AND EXISTS (SELECT 1 FROM dbo.Student WHERE student_no = @student_no)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'A student with this student number already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    -- The schema has a UNIQUE constraint on student_no and SQL Server allows only one NULL,
    -- so a second student without a number cannot be stored. Explain it instead of failing silently.
    IF @student_no IS NULL AND EXISTS (SELECT 1 FROM dbo.Student WHERE student_no IS NULL)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'A student record without a student number already exists. Enter a student number.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    DECLARE @person_id int;
    DECLARE @salt varchar(32);

    -- Store the password in the same salted SHA-256 format as dbo.RegisterSystemAdmin
    -- and dbo.UserLogin. A NULL password stays NULL (the web form requires one).
    IF @password IS NOT NULL
        SET @salt = CONVERT(VARCHAR(32), CRYPT_GEN_RANDOM(16), 2);

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO [dbo].[Person](full_name, email, phone, account_status, [password])
        VALUES (@full_name, @email, @phone, 'Active',
                CASE
                    WHEN @password IS NULL THEN NULL
                    ELSE @salt + '$' + CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', @salt + @password), 2)
                END);
        SET @person_id = SCOPE_IDENTITY();

        INSERT INTO Student (person_id, student_no, current_semester, gpa, language_level, cv, program_id)
        VALUES (@person_id, @student_no, @current_semester, @gpa, @language_level, @cv, @program_id);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SELECT CAST(0 AS bit) AS Success,
               'The student account could not be created. Please check the student number and other details, then try again.' AS Message,
               CAST(NULL AS int) AS PersonId;
        RETURN;
    END CATCH

    SELECT CAST(1 AS bit) AS Success, 'Student account created successfully.' AS Message, @person_id AS PersonId;
END;
GO
PRINT N'Creating Procedure [dbo].[AddThesisArea]...';


GO


CREATE PROCEDURE AddThesisArea
    @opp_id int,
    @area_id int
AS
BEGIN
    INSERT INTO Thesis_Area (opp_id, area_id)
    VALUES (@opp_id, @area_id)
    PRINT 'Thesis Area added successfully';
END;
GO
PRINT N'Creating Procedure [dbo].[AddVisitOutcome]...';


GO

CREATE PROCEDURE AddVisitOutcome(@visit_id int,@outcome varchar(200))
AS
BEGIN
    INSERT INTO Visit_Outcome (visit_id, outcome)
    VALUES (@visit_id, @outcome);
    PRINT 'Visit outcome added successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[AssignInterviewer]...';


GO

CREATE PROCEDURE AssignInterviewer
    @interview_id INT,
    @interviewer_id INT
AS
BEGIN
    INSERT INTO Conducts_Interview (interviewer_id, interview_id)
    VALUES (@interviewer_id, @interview_id);
    
    SELECT 'Interviewer assigned successfully' AS Message;
END;
GO
PRINT N'Creating Procedure [dbo].[ClassifyProgram]...';


GO
CREATE PROCEDURE ClassifyProgram( @program_id int,@field_id int)
AS
BEGIN
    INSERT INTO Program_Field (program_id, field_id)
    VALUES (@program_id, @field_id);
    
    PRINT 'Program classified successfully.' ;
END;
GO
PRINT N'Creating Procedure [dbo].[ClosePlacement]...';


GO

CREATE PROCEDURE ClosePlacement
    @opp_id int,
    @offered_by_rep_id int
AS
BEGIN
    IF EXISTS (SELECT 1 FROM Opportunity WHERE opp_id = @opp_id AND offered_by_rep_id = @offered_by_rep_id)
    BEGIN
        UPDATE Opportunity
        SET [status] = 'Closed'
        WHERE opp_id = @opp_id;
        PRINT 'Placement closed successfully.';
    END
    ELSE
    BEGIN
        PRINT 'Error: Placement not found or you do not have permission to close it.';
    END
END;
GO
PRINT N'Creating Procedure [dbo].[CompleteProfessorVisit]...';


GO

CREATE PROCEDURE CompleteProfessorVisit
    @visit_id int,
    @follow_up_report varchar(1000)
AS
BEGIN
    UPDATE Professor_Visit
    SET status = 'Completed', follow_up_report = @follow_up_report
    WHERE visit_id = @visit_id;
    PRINT 'Visit completed successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[CreateGeneralMoU]...';


GO
CREATE PROCEDURE CreateGeneralMoU(@title varchar(200), @scope varchar(500), @start_date date, @end_date date,
    @partner_uni_id int, @coordinator_id int, @intent varchar(500), @collab_scope varchar(500), @renewal_terms varchar(300))
AS
BEGIN
    DECLARE @agreement_id int;
    INSERT INTO Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
    VALUES (@title, @scope, @start_date, @end_date, 'Active', @partner_uni_id, @coordinator_id);
 
    SET @agreement_id = SCOPE_IDENTITY();
    INSERT INTO General_MoU (agreement_id, intent, collab_scope, renewal_terms)
    VALUES (@agreement_id, @intent, @collab_scope, @renewal_terms);
    
    PRINT 'General MoU created successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[CreateMobilityAgreement]...';


GO

-- 2. (GIU Academic)

CREATE PROCEDURE dbo.CreateMobilityAgreement (
    @title varchar(200),
    @scope varchar(500),
    @start_date date,
    @end_date date,
    @partner_uni_id int,
    @coordinator_id int,
    @exchange_terms varchar(500),
    @double_degree_terms varchar(500),
    @seat_quota int,
    @tuition_arrangement varchar(300)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @end_date < @start_date
        THROW 50003, 'End date cannot be earlier than start date. Select an end date on or after the start date.', 1;

    IF @seat_quota IS NULL OR @seat_quota <= 0
        THROW 50003, 'Seat quota must be greater than 0. Enter a positive number of student seats.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Partner_University WHERE uni_id = @partner_uni_id)
        THROW 50003, 'Selected partner university does not exist. Choose a valid partner university from the list.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.GIU_Academic WHERE person_id = @coordinator_id)
        THROW 50003, 'Coordinator account was not found. Log in with a valid Cooperation Coordinator account.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @agreement_id int;

        INSERT INTO dbo.Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
        VALUES (@title, @scope, @start_date, @end_date, 'Active', @partner_uni_id, @coordinator_id);

        SET @agreement_id = SCOPE_IDENTITY();

        INSERT INTO dbo.Mobility_Agreement (agreement_id, exchange_terms, double_degree_terms, seat_quota, tuition_arrangement)
        VALUES (@agreement_id, @exchange_terms, @double_degree_terms, @seat_quota, @tuition_arrangement);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO
PRINT N'Creating Procedure [dbo].[CreateMobilityProgram]...';


GO

CREATE PROCEDURE CreateMobilityProgram
    @title VARCHAR(200),
    @description VARCHAR(1000),
    @app_open_date DATE,
    @app_close_date DATE,
    @capacity INT,
    @location_mode VARCHAR(30),
    @agreement_id INT,
    @mobility_type VARCHAR(50),
    @duration VARCHAR(50),
    @sending_uni_id INT,
    @host_uni_id INT
AS
BEGIN
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Opportunity (title, [description], [type], [status], app_open_date, app_close_date, capacity, location_mode, agreement_id)
        VALUES (@title, @description, 'Mobility Program','Open', @app_open_date, @app_close_date, @capacity, @location_mode, @agreement_id);

        DECLARE @new_opp_id INT;
        SET @new_opp_id = SCOPE_IDENTITY();

        INSERT INTO Mobility_Program (opp_id, mobility_type, duration, sending_uni_id, host_uni_id)
        VALUES (@new_opp_id, @mobility_type, @duration, @sending_uni_id, @host_uni_id);

        COMMIT TRANSACTION;

        SELECT @new_opp_id AS opp_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO
PRINT N'Creating Procedure [dbo].[CreateParticipation]...';


GO
CREATE PROCEDURE CreateParticipation
    @app_id INT,
    @start_date DATE,
    @end_date DATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @opp_id INT, @opp_type VARCHAR(50), @host_uni_id INT, @new_part_id INT;

    IF NOT EXISTS (
        SELECT 1
        FROM Application
        WHERE app_id = @app_id AND status = 'Accepted'
    )
    BEGIN
        PRINT 'Cannot create participation. The application is not accepted.';
        RETURN;
    END;

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @opp_id = a.opp_id, @opp_type = o.type
        FROM Application a
        INNER JOIN Opportunity o ON o.opp_id = a.opp_id
        WHERE a.app_id = @app_id;

        INSERT INTO Participation ([status], start_date, end_date, app_id)
        VALUES ('Active', @start_date, @end_date, @app_id);

        SET @new_part_id = SCOPE_IDENTITY();

        IF @opp_type = 'Mobility Program'
        BEGIN
            SELECT @host_uni_id = host_uni_id
            FROM Mobility_Program
            WHERE opp_id = @opp_id;

            INSERT INTO Mobility (part_id, host_uni_id)
            VALUES (@new_part_id, @host_uni_id);
        END;
        ELSE IF @opp_type = 'Short Program'
        BEGIN
            INSERT INTO Program_Participation (part_id)
            VALUES (@new_part_id);
        END;

        COMMIT TRANSACTION;
        SELECT @new_part_id AS part_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH;
END;
GO
PRINT N'Creating Procedure [dbo].[CreateResearchAgreement]...';


GO

CREATE PROCEDURE CreateResearchAgreement(@title varchar(200), @scope varchar(500), @start_date date, @end_date date,
    @partner_uni_id int, @coordinator_id int, @ip_terms varchar(500), @funding_framework varchar(300))
AS
BEGIN
    DECLARE @agreement_id int;
    INSERT INTO Cooperation_Agreement (title, scope, start_date, end_date, status, partner_uni_id, coordinator_id)
    VALUES (@title, @scope, @start_date, @end_date, 'Active', @partner_uni_id, @coordinator_id);
    
    SET @agreement_id = SCOPE_IDENTITY();
    
    INSERT INTO Research_Agreement (agreement_id, ip_terms, funding_framework)
    VALUES (@agreement_id, @ip_terms, @funding_framework);
    
    PRINT 'Research Agreement created successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[CreateResearchProject]...';


GO


CREATE PROCEDURE CreateResearchProject
(@title varchar(200), @description varchar(1000), @start_date date, @end_date date,
@res_agreement_id int, @academic_id int)

AS
BEGIN

    INSERT INTO Research_Project (title,description,start_date,end_date, res_agreement_id,status)
    VALUES (@title, @description, @start_date, @end_date,@res_agreement_id,'Active')

    DECLARE @new_project_id INT;
    SET @new_project_id = SCOPE_IDENTITY();

    INSERT INTO GIU_Participates (project_id, academic_id, role)
    VALUES (@new_project_id, @academic_id, 'Principal Investigator')

    PRINT 'Project created successfully with ID: ' + CAST(@new_project_id AS varchar(10));
END;
GO
PRINT N'Creating Procedure [dbo].[CreateShortProgram]...';


GO


-- 3. (GIU Academic)
CREATE PROCEDURE CreateShortProgram
    @title VARCHAR(200),
    @description VARCHAR(1000),
    @app_open_date DATE,
    @app_close_date DATE,
    @capacity INT,
    @location_mode VARCHAR(30),
    @agreement_id INT,
    @duration VARCHAR(50),
    @location VARCHAR(100),
    @hosting_arrangements VARCHAR(300),
    @host_uni_id INT
AS
BEGIN
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Opportunity (title, [description], [type], [status], app_open_date, app_close_date, capacity, location_mode, agreement_id)
        VALUES (@title, @description, 'Short Program','Open', @app_open_date, @app_close_date, @capacity, @location_mode, @agreement_id);

        DECLARE @new_opp_id INT;
        SET @new_opp_id = SCOPE_IDENTITY();

        INSERT INTO Short_Program (opp_id, duration, [location], hosting_arrangements, host_uni_id)
        VALUES (@new_opp_id, @duration, @location, @hosting_arrangements, @host_uni_id);

        COMMIT TRANSACTION;

        SELECT @new_opp_id AS opp_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO
PRINT N'Creating Procedure [dbo].[DecideApplication]...';


GO

CREATE PROCEDURE DecideApplication
    @app_id INT,
    @status VARCHAR(20)
AS
BEGIN
    DECLARE @opp_id INT, @student_id INT;

    SELECT @opp_id = opp_id, @student_id = student_id
    FROM Application
    WHERE app_id = @app_id;

    IF @opp_id IS NULL
    BEGIN
        PRINT 'Application not found.';
        RETURN;
    END;

    IF @status = 'Accepted'
       AND dbo.GetRemainingCapacity(@opp_id) <= 0
    BEGIN
        PRINT 'Cannot accept application. The opportunity is full.';
        RETURN;
    END;

    IF @status = 'Accepted'
       AND EXISTS (
            SELECT 1
            FROM Thesis_Topic
            WHERE opp_id = @opp_id
       )
       AND dbo.HasAcceptedThesis(@student_id) = 1
    BEGIN
        PRINT 'Cannot accept application. The student already has an accepted thesis.';
        RETURN;
    END;

    UPDATE Application
    SET status = @status, decision_date = CURRENT_TIMESTAMP
    WHERE app_id = @app_id;
    
    SELECT 'Application decision recorded successfully' AS Message;
END;
GO
PRINT N'Creating Procedure [dbo].[DecideCourseEquivalency]...';


GO

CREATE PROCEDURE DecideCourseEquivalency
    @part_id INT,
    @host_course_title VARCHAR(150),
    @approval_status VARCHAR(30)
AS
BEGIN
    UPDATE Course_Equivalency
    SET approval_status = @approval_status
    WHERE part_id = @part_id AND host_course_title = @host_course_title;
    
    SELECT 'Course equivalency decision recorded successfully' AS Message;
END;
GO
PRINT N'Creating Procedure [dbo].[DeclarePartnerInterest]...';


GO



CREATE PROCEDURE DeclarePartnerInterest
    @partner_prof_id int, @area_id int
AS
BEGIN
    INSERT INTO PP_Interest (partner_prof_id, area_id)
    VALUES (@partner_prof_id, @area_id);

    PRINT 'Research interest declared successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[DeclareResearchInterest]...';


GO

CREATE PROCEDURE DeclareResearchInterest
    @academic_id int,
    @area_id int
AS
BEGIN
    INSERT INTO GIU_Interest (academic_id, area_id)
    VALUES (@academic_id,@area_id)
    PRINT 'Research interest declared successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[EvaluateInterview]...';


GO


CREATE PROCEDURE EvaluateInterview
    @interview_id int,
    @outcome varchar(50),
    @notes varchar(500)
AS
BEGIN
    UPDATE Interview
    SET outcome = @outcome,notes = @notes
    WHERE interview_id = @interview_id;
    PRINT 'Interview evaluated and updated successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[JoinResearchProject]...';


GO

CREATE PROCEDURE JoinResearchProject
    @partner_prof_id int, @project_id int, @role varchar(50)
AS
BEGIN
    INSERT INTO PP_Participates (project_id, partner_prof_id, role)
    VALUES (@project_id, @partner_prof_id, @role);
    PRINT 'Joined research project successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[LinkFundingToMobility]...';


GO

CREATE PROCEDURE LinkFundingToMobility
    @fund_id INT,
    @part_id INT
AS
BEGIN
    INSERT INTO Fund_Supports_Mobility (fund_id, part_id)
    VALUES (@fund_id, @part_id);
    
    SELECT 'Funding linked to mobility successfully' AS Message;
END;
GO
PRINT N'Creating Procedure [dbo].[LinkProjectToFunding]...';


GO


CREATE PROCEDURE LinkProjectToFunding
    @project_id int,
    @fund_id int

AS
BEGIN

    INSERT INTO Project_Targets_Fund (project_id,fund_id)
    VALUES (@project_id, @fund_id)

    PRINT 'Project is linked to Funding Successfully';

END;
GO
PRINT N'Creating Procedure [dbo].[MarkAllNotificationsRead]...';


GO

CREATE PROCEDURE MarkAllNotificationsRead
    @recipient_id INT
AS
BEGIN
    DECLARE @updated_count INT;

    UPDATE Notification
    SET read_status = 'Read'
    WHERE recipient_id = @recipient_id
      AND read_status = 'Unread';

    SET @updated_count = @@ROWCOUNT;

    SELECT CAST(@updated_count AS VARCHAR(10))
           + ' notifications marked as read' AS Confirmation;
END;
GO
PRINT N'Creating Procedure [dbo].[MarkNotificationRead]...';


GO

CREATE PROCEDURE MarkNotificationRead
    @notif_id INT,
    @recipient_id INT
AS
BEGIN
    UPDATE Notification
    SET read_status = 'Read'
    WHERE notif_id = @notif_id
      AND recipient_id = @recipient_id;

    IF @@ROWCOUNT > 0
        PRINT 'Notification marked as read';
    ELSE
        PRINT 'Notification not found';
END;
GO
PRINT N'Creating Procedure [dbo].[NotifyApplicationStatus]...';


GO

CREATE PROCEDURE NotifyApplicationStatus
    @app_id INT
AS
BEGIN
    DECLARE @student_id INT;
    DECLARE @status VARCHAR(30);
    DECLARE @message VARCHAR(255);

    SELECT
        @student_id = student_id,
        @status = status
    FROM Application
    WHERE app_id = @app_id;

    IF @student_id IS NULL
    BEGIN
        PRINT 'Application not found';
        RETURN;
    END;

    SET @message = 'Your application status is now: ' + @status;

    INSERT INTO Notification
    (
        [message],
        timestamp,
        category,
        urgency,
        read_status,
        recipient_id
    )
    VALUES
    (
        @message,
        GETDATE(),
        'Application',
        'Medium',
        'Unread',
        @student_id
    );

    SELECT @message AS NotificationMessage;
END;
GO
PRINT N'Creating Procedure [dbo].[NotifyUpcomingDeadlines]...';


GO

CREATE PROCEDURE NotifyUpcomingDeadlines
    @days_ahead INT
AS
BEGIN
    DECLARE @count INT;
    
    SELECT @count = COUNT(DISTINCT s.person_id)
    FROM Opportunity o
    INNER JOIN Opp_Eligible_Program oep ON o.opp_id = oep.opp_id
    INNER JOIN Student s ON oep.program_id = s.program_id
    WHERE DATEDIFF(day, CURRENT_TIMESTAMP, o.app_close_date) = @days_ahead
      AND o.status = 'Open'
      AND NOT EXISTS (
          SELECT 1
          FROM Application a
          WHERE a.student_id = s.person_id
            AND a.opp_id = o.opp_id
      );

    INSERT INTO Notification (message, timestamp, category, urgency, read_status, recipient_id)
    SELECT 
        'Opportunity closing soon', 
        CURRENT_TIMESTAMP, 
        'Reminder', 
        'High', 
        'Unread', 
        s.person_id
    FROM Opportunity o
    INNER JOIN Opp_Eligible_Program oep ON o.opp_id = oep.opp_id
    INNER JOIN Student s ON oep.program_id = s.program_id
    WHERE DATEDIFF(day, CURRENT_TIMESTAMP, o.app_close_date) = @days_ahead
      AND o.status = 'Open'
      AND NOT EXISTS (
          SELECT 1
          FROM Application a
          WHERE a.student_id = s.person_id
            AND a.opp_id = o.opp_id
      );
      
    SELECT CAST(@count AS VARCHAR(20)) + ' notifications sent' AS Message;
END;
GO
PRINT N'Creating Procedure [dbo].[NotifyVisitAgenda]...';


GO

CREATE PROCEDURE NotifyVisitAgenda(@visit_id int)
AS
BEGIN
    DECLARE @partner_prof_id int, @coordinator_id int;
    SELECT @partner_prof_id = partner_prof_id, @coordinator_id = coordinator_id
    FROM Professor_Visit
    WHERE visit_id = @visit_id;
    
    INSERT INTO Notification (message, timestamp, category, urgency, read_status, recipient_id)
    VALUES ('Your visit agenda has been updated.', GETDATE(), 'Visit Agenda', 'Medium', 'Unread', @partner_prof_id);
    
    INSERT INTO Notification (message, timestamp, category, urgency, read_status, recipient_id)
    VALUES ('The visit agenda you are coordinating has been updated.', GETDATE(), 'Visit Agenda', 'Medium', 'Unread', @coordinator_id);
    
    PRINT 'Notifications sent successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[OfferPlacement]...';


GO

CREATE PROCEDURE OfferPlacement
    @opp_id int,
    @offered_by_rep_id int

AS
BEGIN
    UPDATE Opportunity
    SET offered_by_rep_id = @offered_by_rep_id
    WHERE opp_id = @opp_id

    PRINT 'Existing Opportunity is offered Successfully';
END;
GO
PRINT N'Creating Procedure [dbo].[RecordCourseEquivalency]...';


GO

CREATE PROCEDURE RecordCourseEquivalency
    @part_id INT,
    @host_course_title VARCHAR(150),
    @host_credits DECIMAL(4,1),
    @transferred_credits DECIMAL(4,1),
    @giu_course_id INT
AS
BEGIN
    INSERT INTO Course_Equivalency (part_id, host_course_title, host_credits, transferred_credits, giu_course_id, approval_status)
    VALUES (@part_id, @host_course_title, @host_credits, @transferred_credits, @giu_course_id, 'Pending');
    
    SELECT 'Course equivalency recorded successfully' AS Message;
END;
GO
PRINT N'Creating Procedure [dbo].[RecordResearchOutput]...';


GO


CREATE PROCEDURE RecordResearchOutput
    @project_id int,
    @type varchar(30),
    @title varchar(200),
    @date date,
    @reference varchar(200),
    @status varchar(30)

AS
BEGIN

    INSERT INTO Research_Output (project_id, [type], title, [date], reference, [status])
    VALUES (@project_id, @type, @title, @date, @reference, @status)

    DECLARE @new_output_id INT;
    SET @new_output_id = SCOPE_IDENTITY();

    PRINT 'Research Output Recorded successfully with output_id: ' + CAST(@new_output_id AS VARCHAR(10));
END;
GO
PRINT N'Creating Procedure [dbo].[RegisterInterviewer]...';


GO
CREATE PROCEDURE RegisterInterviewer(@person_id int, @role varchar(100))
AS
BEGIN


IF NOT EXISTS(SELECT 1 FROM Interviewer WHERE person_id = @person_id)
BEGIN
    INSERT INTO Interviewer(person_id,role) VALUES(@person_id,@role);
     PRINT 'Interviewer registered successfully';
END
ELSE
    BEGIN
        PRINT 'User is already registered as an interviewer';
    END
end;
GO
PRINT N'Creating Procedure [dbo].[RegisterSystemAdmin]...';


GO
CREATE PROCEDURE dbo.RegisterSystemAdmin
    @full_name VARCHAR(150),
    @email VARCHAR(150),
    @phone VARCHAR(30),
    @password VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF EXISTS (SELECT 1 FROM dbo.Person WHERE email = @email)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'An account with this email already exists.' AS Message, CAST(NULL AS int) AS PersonId;
        RETURN;
    END

    DECLARE @salt VARCHAR(32) = CONVERT(VARCHAR(32), CRYPT_GEN_RANDOM(16), 2);
    DECLARE @person_id INT;

    BEGIN TRANSACTION;

    INSERT INTO dbo.Person (full_name, email, phone, account_status, [password])
    VALUES (@full_name, @email, @phone, 'Active',
            @salt + '$' + CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', @salt + @password), 2));

    SET @person_id = SCOPE_IDENTITY();

    INSERT INTO dbo.System_Admin (person_id)
    VALUES (@person_id);

    COMMIT TRANSACTION;

    SELECT CAST(1 AS bit) AS Success, 'System admin account created successfully.' AS Message, @person_id AS PersonId;
END;
GO
PRINT N'Creating Procedure [dbo].[RegisterTopicProvider]...';


GO

CREATE PROCEDURE RegisterTopicProvider(@person_id int)
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Topic_Provider WHERE person_id = @person_id)
    BEGIN
        INSERT INTO Topic_Provider(person_id) VALUES (@person_id);
        PRINT 'User Registered';
    END
    ELSE
    BEGIN
        PRINT 'User Already Registered';
    END
end;
GO
PRINT N'Creating Procedure [dbo].[RemoveResearchInterest]...';


GO

CREATE PROCEDURE RemoveResearchInterest
    @academic_id int,
    @area_id int
AS
BEGIN
    DELETE FROM GIU_Interest
    WHERE academic_id = @academic_id AND area_id = @area_id;
    PRINT 'Research interest removed successfully.';

END;
GO
PRINT N'Creating Procedure [dbo].[RequestVisit]...';


GO

CREATE PROCEDURE dbo.RequestVisit
    @partner_prof_id int,
    @agreement_id int,
    @host_faculty_id int,
    @start_date date,
    @end_date date,
    @purpose varchar(300)
AS
BEGIN
    SET NOCOUNT ON;

    IF @end_date < @start_date
        THROW 50003, 'End date cannot be earlier than start date. Select an end date on or after the start date.', 1;

    IF @start_date < CAST(GETDATE() AS DATE)
        THROW 50003, 'Visit start date cannot be in the past. Choose today or a future date.', 1;

    DECLARE @coord_id int, @ag_status varchar(30), @ag_uni_id int;
    SELECT @coord_id = coordinator_id, @ag_status = status, @ag_uni_id = partner_uni_id
    FROM dbo.Cooperation_Agreement
    WHERE agreement_id = @agreement_id;

    IF @coord_id IS NULL OR @ag_uni_id IS NULL
        THROW 50003, 'Selected cooperation agreement does not exist. Choose a valid agreement.', 1;

    IF @ag_status <> 'Active'
        THROW 50003, 'Visit requests can only be submitted under an Active agreement.', 1;

    DECLARE @prof_uni_id int;
    SELECT @prof_uni_id = PD.partner_uni_id
    FROM dbo.Partner_Professor PP
    INNER JOIN dbo.Partner_Department PD ON PP.pdept_id = PD.pdept_id
    WHERE PP.person_id = @partner_prof_id;

    IF @prof_uni_id IS NULL OR @prof_uni_id <> @ag_uni_id
        THROW 50003, 'You can only request a visit under an agreement belonging to your own partner university.', 1;

    INSERT INTO dbo.Professor_Visit (start_date, end_date, status, purpose, host_faculty_id, coordinator_id, partner_prof_id, agreement_id)
    VALUES (@start_date, @end_date, 'Pending', @purpose, @host_faculty_id, @coord_id, @partner_prof_id, @agreement_id);
END;
GO
PRINT N'Creating Procedure [dbo].[ScheduleInterview]...';


GO

CREATE PROCEDURE ScheduleInterview
    @app_id INT,
    @date DATE,
    @time TIME,
    @location_mode VARCHAR(30)
AS
BEGIN
    INSERT INTO Interview (app_id, date, time, location_mode)
    VALUES (@app_id, @date, @time, @location_mode);
    
    DECLARE @new_interview_id INT;
    SET @new_interview_id = SCOPE_IDENTITY();
    
    SELECT @new_interview_id AS interview_id;
END;
GO
PRINT N'Creating Procedure [dbo].[ScheduleProfessorVisit]...';


GO

CREATE PROCEDURE dbo.ScheduleProfessorVisit (
    @partner_prof_id int,
    @host_faculty_id int,
    @coordinator_id int,
    @agreement_id int,
    @start_date date,
    @end_date date,
    @purpose varchar(300),
    @travel_arr varchar(300),
    @accommodation_arr varchar(300)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @end_date < @start_date
        THROW 50003, 'End date cannot be earlier than start date. Select an end date on or after the start date.', 1;

    IF @start_date < CAST(GETDATE() AS DATE)
        THROW 50003, 'Visit start date cannot be in the past. Choose today or a future date.', 1;

    DECLARE @ag_status varchar(30), @ag_uni_id int;
    SELECT @ag_status = status, @ag_uni_id = partner_uni_id
    FROM dbo.Cooperation_Agreement
    WHERE agreement_id = @agreement_id;

    IF @ag_uni_id IS NULL
        THROW 50003, 'Selected cooperation agreement does not exist. Choose a valid agreement.', 1;

    IF @ag_status <> 'Active'
        THROW 50003, 'Visits can only be scheduled under an Active agreement. Select an Active agreement.', 1;

    DECLARE @prof_uni_id int;
    SELECT @prof_uni_id = PD.partner_uni_id
    FROM dbo.Partner_Professor PP
    INNER JOIN dbo.Partner_Department PD ON PP.pdept_id = PD.pdept_id
    WHERE PP.person_id = @partner_prof_id;

    IF @prof_uni_id IS NULL
        THROW 50003, 'Selected partner professor was not found. Choose a valid professor.', 1;

    IF @prof_uni_id <> @ag_uni_id
        THROW 50003, 'Selected professor does not belong to the agreement''s partner university. Choose a professor from the matching university.', 1;

    INSERT INTO dbo.Professor_Visit (start_date, end_date, purpose, travel_arr, accommodation_arr, status, partner_prof_id, host_faculty_id, coordinator_id, agreement_id)
    VALUES (@start_date, @end_date, @purpose, @travel_arr, @accommodation_arr, 'Scheduled', @partner_prof_id, @host_faculty_id, @coordinator_id, @agreement_id);
END;
GO
PRINT N'Creating Procedure [dbo].[SendNotification]...';


GO

CREATE PROCEDURE SendNotification
    (@recipient_id int,
    @message varchar(500),
    @category varchar(30),
    @urgency varchar(20))
AS
BEGIN
    
    INSERT INTO Notification (message, timestamp, category, urgency, read_status, recipient_id)
    VALUES (@message, GETDATE(), @category, @urgency, 'Unread', @recipient_id);
    
    PRINT 'Notification sent successfully.' ;
END;
GO
PRINT N'Creating Procedure [dbo].[SubmitApplication]...';


GO


CREATE PROCEDURE dbo.SubmitApplication
    @student_id INT, @opp_id INT, @info VARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;

    IF (SELECT COUNT(*) FROM Opportunity WHERE opp_id = @opp_id AND status = 'Open') = 0
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Cannot submit application. Opportunity is not open.' AS Message;
    END
    ELSE IF (SELECT COUNT(*) FROM Application WHERE student_id = @student_id AND opp_id = @opp_id) > 0
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Cannot submit application. You have already applied for this opportunity.' AS Message;
    END
    ELSE IF @opp_id NOT IN (SELECT opp_id FROM dbo.ViewEligibleOpportunities(@student_id))
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Cannot submit application. You are not eligible for this opportunity. Check the opportunity requirements (program, prerequisite courses, and skills).' AS Message;
    END
    ELSE
    BEGIN
        INSERT INTO Application (student_id, opp_id, app_date, status, info)
        VALUES (@student_id, @opp_id, GETDATE(), 'Pending', @info);
        SELECT CAST(1 AS bit) AS Success, 'Application submitted successfully.' AS Message;
    END
END;
GO
PRINT N'Creating Procedure [dbo].[SubmitThesisTopic]...';


GO

CREATE PROCEDURE SubmitThesisTopic
    @provider_id int,
    @title varchar(200),
    @description varchar(1000),
    @app_open_date date,
    @app_close_date date,
    @capacity int,
    @location_mode varchar(30),
    @agreement_id int,
    @expected_outcomes varchar(500),
    @funding_info varchar(300),
    @travel_info varchar(300),
    @accommodation_info varchar(300),
    @supervisor_id int,
    @co_supervisor_id int
AS
BEGIN
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO Opportunity (title, [description], [type], [status], app_open_date, app_close_date, capacity, location_mode, agreement_id)
        VALUES (@title, @description, 'Thesis', 'Open', @app_open_date, @app_close_date, @capacity, @location_mode, @agreement_id);

        DECLARE @new_opp_id INT;
        SET @new_opp_id = SCOPE_IDENTITY();

        INSERT INTO Thesis_Topic (opp_id, expected_outcomes, funding_info, travel_info, accommodation_info, supervisor_id, co_supervisor_id, provider_id)
        VALUES (@new_opp_id, @expected_outcomes, @funding_info, @travel_info, @accommodation_info, @supervisor_id, @co_supervisor_id, @provider_id);

        COMMIT TRANSACTION;

        PRINT 'Thesis Topic submitted successfully with Opp ID: ' + CAST(@new_opp_id AS VARCHAR(10));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO
PRINT N'Creating Procedure [dbo].[UpdateAccountStatus]...';


GO

CREATE PROCEDURE dbo.UpdateAccountStatus(@person_id int, @account_status varchar(20))
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.Person WHERE person_id = @person_id)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Person not found.' AS Message;
        RETURN;
    END

    UPDATE Person SET account_status = @account_status WHERE person_id = @person_id;
    SELECT CAST(1 AS bit) AS Success, 'Account status updated to ' + @account_status + '.' AS Message;
END;
GO
PRINT N'Creating Procedure [dbo].[UpdateAgreementStatus]...';


GO


CREATE PROCEDURE dbo.UpdateAgreementStatus (
    @agreement_id int,
    @status varchar(30)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @status NOT IN ('Active', 'Expired', 'Terminated', 'Suspended')
        THROW 50003, 'Invalid agreement status. Choose Active, Expired, Terminated, or Suspended.', 1;

    UPDATE dbo.Cooperation_Agreement
    SET status = @status
    WHERE agreement_id = @agreement_id;

    IF @@ROWCOUNT = 0
        THROW 50003, 'Agreement not found. Verify the agreement ID and try again.', 1;
END;
GO
PRINT N'Creating Procedure [dbo].[UpdateCompanyProfile]...';


GO


CREATE PROCEDURE UpdateCompanyProfile
    @person_id int,
    @company_name varchar(150),
    @sector varchar(100),
    @position varchar(100),
    @location varchar(100)

AS
BEGIN
    UPDATE Company_Rep
    SET company_name = @company_name, sector = @sector, position = @position, location = @location
    WHERE person_id = @person_id

    PRINT 'Company Details are Updated Successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[UpdateMobilityStatus]...';


GO

CREATE PROCEDURE UpdateMobilityStatus
    @part_id INT,
    @pre_travel_status VARCHAR(50),
    @during_status VARCHAR(50),
    @post_status VARCHAR(50),
    @final_outcome VARCHAR(300)
AS
BEGIN
    UPDATE Mobility
    SET pre_travel_status = @pre_travel_status,
        during_status = @during_status,
        post_status = @post_status,
        final_outcome = @final_outcome
    WHERE part_id = @part_id;
    
    SELECT 'Mobility status updated successfully' AS Message;
END;
GO
PRINT N'Creating Procedure [dbo].[UpdateOpportunityStatus]...';


GO

CREATE PROCEDURE UpdateOpportunityStatus
    @opp_id   INT ,
    @status  VARCHAR(30)
AS
BEGIN
       UPDATE Opportunity
      SET status= @status
    WHERE opp_id = @opp_id;
    
    SELECT 'Opportunity status updated successfully' AS Message;
END;
GO
PRINT N'Creating Procedure [dbo].[UpdatePersonContact]...';


GO


CREATE PROCEDURE UpdatePersonContact(@person_id int, @email varchar(150)
, @phone varchar(30)) 
AS
BEGIN
UPDATE Person
    SET email = @email, phone = @phone
    WHERE person_id = @person_id;
 PRINT 'Contact details updated successfully.'  
end;
GO
PRINT N'Creating Procedure [dbo].[UpdateProfilePicture]...';


GO
CREATE PROCEDURE dbo.UpdateProfilePicture
    @person_id INT,
    @profile_picture VARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Person WHERE person_id = @person_id)
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'User not found.' AS Message;
        RETURN;
    END

    UPDATE dbo.Person
    SET profile_picture = @profile_picture
    WHERE person_id = @person_id;

    SELECT CAST(1 AS bit) AS Success, 'Profile picture updated successfully.' AS Message;
END;
GO
PRINT N'Creating Procedure [dbo].[UpdateProgramParticipation]...';


GO

CREATE PROCEDURE UpdateProgramParticipation
    @part_id INT,
    @payment_status VARCHAR(30),
    @visa_status VARCHAR(30),
    @travel_status VARCHAR(30)
AS
BEGIN
    UPDATE Program_Participation
    SET payment_status = @payment_status,
        visa_status = @visa_status,
        travel_status = @travel_status
    WHERE part_id = @part_id;
    
    SELECT 'Program participation updated successfully' AS Message;
END;
GO
PRINT N'Creating Procedure [dbo].[UpdateStudentProfile]...';


GO
CREATE PROCEDURE UpdateStudentProfile
    @person_id int,
    @current_semester int,
    @language_level varchar(30),
    @cv varchar(300)
AS
BEGIN
    -- No SET NOCOUNT ON here: the web app also checks the row count of the UPDATE.
    IF @current_semester IS NULL OR @language_level IS NULL
        THROW 50003, 'Current semester and language level are required.', 1;

    IF @current_semester NOT BETWEEN 1 AND 20
        THROW 50003, 'Current semester must be between 1 and 20.', 1;

    IF @language_level NOT IN ('A1', 'A2', 'B1', 'B2', 'C1', 'C2')
        THROW 50003, 'Language level is not allowed.', 1;

    UPDATE Student
    SET current_semester = @current_semester,
        language_level = @language_level,
        cv = @cv
    WHERE person_id = @person_id;

    -- No student with that id: say so instead of printing success.
    IF @@ROWCOUNT = 0
        THROW 50004, 'No student record was found for that person.', 1;

    PRINT 'Student profile updated successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[UpdateThesisTopic]...';


GO



CREATE PROCEDURE UpdateThesisTopic
    @opp_id int,
    @description varchar(1000),
    @capacity int,
    @app_close_date date
AS
BEGIN
    UPDATE Opportunity
    SET description = @description, capacity = @capacity, app_close_date = @app_close_date
    WHERE opp_id = @opp_id
    PRINT 'Thesis Topic is updated successfully';
END;
GO
PRINT N'Creating Procedure [dbo].[UpdateVisitStatus]...';


GO

CREATE PROCEDURE dbo.UpdateVisitStatus (
    @visit_id int,
    @status varchar(30)
)
AS
BEGIN
    SET NOCOUNT ON;

    IF @status NOT IN ('Pending', 'Scheduled', 'Completed', 'Cancelled')
        THROW 50003, 'Invalid visit status. Choose Pending, Scheduled, Completed, or Cancelled.', 1;

    UPDATE dbo.Professor_Visit
    SET status = @status
    WHERE visit_id = @visit_id;

    IF @@ROWCOUNT = 0
        THROW 50003, 'Visit not found. Verify the visit ID and try again.', 1;
END;
GO
PRINT N'Creating Procedure [dbo].[UploadApplicationDocument]...';


GO

CREATE PROCEDURE UploadApplicationDocument
    @app_id int, @doc_type varchar(50), @file_ref varchar(300)
AS
BEGIN
    INSERT INTO Application_Document (app_id, doc_type, file_ref, upload_date)
    VALUES (@app_id, @doc_type, @file_ref, GETDATE());
    PRINT 'Application document uploaded successfully.';
END;
GO
PRINT N'Creating Procedure [dbo].[UserLogin]...';


GO
CREATE PROCEDURE dbo.UserLogin
    @email VARCHAR(150),
    @password VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @person_id INT;
    DECLARE @status VARCHAR(20);
    DECLARE @name VARCHAR(150);
    DECLARE @stored_password VARCHAR(100);
    DECLARE @password_ok BIT = 0;
    DECLARE @salt VARCHAR(32);

    SELECT @person_id = p.person_id,
           @status = p.account_status,
           @name = p.full_name,
           @stored_password = p.[password]
    FROM dbo.Person p
    WHERE p.email = @email;

    IF @stored_password IS NOT NULL
    BEGIN
        IF LEN(@stored_password) = 97 AND SUBSTRING(@stored_password, 33, 1) = '$'
        BEGIN
            -- stored as: 32-char salt + '$' + 64-char SHA-256 hash
            IF CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', LEFT(@stored_password, 32) + @password), 2) = RIGHT(@stored_password, 64)
                SET @password_ok = 1;
        END
        ELSE IF @stored_password = @password COLLATE Latin1_General_CS_AS
        BEGIN
            SET @password_ok = 1;

            -- legacy plaintext password: upgrade it to a salted hash on this login
            SET @salt = CONVERT(VARCHAR(32), CRYPT_GEN_RANDOM(16), 2);
            UPDATE dbo.Person
            SET [password] = @salt + '$' + CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', @salt + @password), 2)
            WHERE person_id = @person_id;
        END
    END

    IF @person_id IS NULL OR @password_ok = 0
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Invalid email or password.' AS Message,
               CAST(NULL AS int) AS PersonId, CAST(NULL AS varchar(150)) AS FullName, CAST(NULL AS varchar(50)) AS Role;
        RETURN;
    END

    IF @status <> 'Active'
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Account is not active. Please contact an administrator.' AS Message,
               @person_id AS PersonId, @name AS FullName, CAST(NULL AS varchar(50)) AS Role;
        RETURN;
    END

    DECLARE @role VARCHAR(50) = 'User';
    IF EXISTS (SELECT 1 FROM dbo.System_Admin WHERE person_id = @person_id) SET @role = 'Admin';
    ELSE IF EXISTS (SELECT 1 FROM dbo.Student WHERE person_id = @person_id) SET @role = 'Student';
    ELSE IF EXISTS (SELECT 1 FROM dbo.GIU_Academic WHERE person_id = @person_id) SET @role = 'Coordinator';
    ELSE IF EXISTS (SELECT 1 FROM dbo.Topic_Provider WHERE person_id = @person_id) SET @role = 'TopicProvider';
    ELSE IF EXISTS (SELECT 1 FROM dbo.Company_Rep WHERE person_id = @person_id) SET @role = 'CompanyRep';
    ELSE IF EXISTS (SELECT 1 FROM dbo.Partner_Professor WHERE person_id = @person_id) SET @role = 'PartnerProfessor';
    ELSE IF EXISTS (SELECT 1 FROM dbo.Interviewer WHERE person_id = @person_id) SET @role = 'Interviewer';

    DECLARE @profile_picture VARCHAR(500);
    SELECT @profile_picture = p.profile_picture FROM dbo.Person p WHERE p.person_id = @person_id;

    SELECT CAST(1 AS bit) AS Success, 'Login successful.' AS Message,
           @person_id AS PersonId, @name AS FullName, @role AS Role, @profile_picture AS ProfilePicture;
END;
GO
PRINT N'Creating Procedure [dbo].[WithdrawApplication]...';


GO

CREATE PROCEDURE dbo.WithdrawApplication
    @app_id INT, @student_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF (SELECT COUNT(*) FROM Application
        WHERE app_id = @app_id AND student_id = @student_id AND status = 'Pending') = 0
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Cannot withdraw application. It was not found or is no longer pending.' AS Message;
    END
    ELSE
    BEGIN
        UPDATE Application
        SET status = 'Withdrawn'
        WHERE app_id = @app_id AND student_id = @student_id;
        SELECT CAST(1 AS bit) AS Success, 'Application withdrawn successfully.' AS Message;
    END
END;
GO
PRINT N'Checking existing data against newly created constraints';


GO
USE [GIU_Germany_Connect];


GO
ALTER TABLE [dbo].[System_Admin] WITH CHECK CHECK CONSTRAINT [FK_System_Admin_Person];


GO
CREATE TABLE [#__checkStatus] (
    id           INT            IDENTITY (1, 1) PRIMARY KEY CLUSTERED,
    [Schema]     NVARCHAR (256),
    [Table]      NVARCHAR (256),
    [Constraint] NVARCHAR (256)
);

SET NOCOUNT ON;

DECLARE tableconstraintnames CURSOR LOCAL FORWARD_ONLY
    FOR SELECT SCHEMA_NAME([schema_id]),
               OBJECT_NAME([parent_object_id]),
               [name],
               0
        FROM   [sys].[objects]
        WHERE  [parent_object_id] IN (OBJECT_ID(N'dbo.Agenda_Item'), OBJECT_ID(N'dbo.Application'), OBJECT_ID(N'dbo.Application_Document'), OBJECT_ID(N'dbo.Company_Rep'), OBJECT_ID(N'dbo.Completed_Course'), OBJECT_ID(N'dbo.Conducts_Interview'), OBJECT_ID(N'dbo.Cooperation_Agreement'), OBJECT_ID(N'dbo.Course'), OBJECT_ID(N'dbo.Course_Equivalency'), OBJECT_ID(N'dbo.Department'), OBJECT_ID(N'dbo.Fund_Supports_Mobility'), OBJECT_ID(N'dbo.General_MoU'), OBJECT_ID(N'dbo.GIU'), OBJECT_ID(N'dbo.GIU_Academic'), OBJECT_ID(N'dbo.GIU_Interest'), OBJECT_ID(N'dbo.GIU_Participates'), OBJECT_ID(N'dbo.Interview'), OBJECT_ID(N'dbo.Interviewer'), OBJECT_ID(N'dbo.Mob_Agr_Program'), OBJECT_ID(N'dbo.Mob_Agr_Semester'), OBJECT_ID(N'dbo.Mobility'), OBJECT_ID(N'dbo.Mobility_Agreement'), OBJECT_ID(N'dbo.Mobility_Program'), OBJECT_ID(N'dbo.Notification'), OBJECT_ID(N'dbo.Opp_Eligible_Program'), OBJECT_ID(N'dbo.Opp_Field'), OBJECT_ID(N'dbo.Opp_Language_Req'), OBJECT_ID(N'dbo.Opp_Prereq_Course'), OBJECT_ID(N'dbo.Opp_Relevant_Date'), OBJECT_ID(N'dbo.Opp_Skill'), OBJECT_ID(N'dbo.Opportunity'), OBJECT_ID(N'dbo.Participation'), OBJECT_ID(N'dbo.Partner_Department'), OBJECT_ID(N'dbo.Partner_Professor'), OBJECT_ID(N'dbo.Partner_Program'), OBJECT_ID(N'dbo.Partner_Program_Field'), OBJECT_ID(N'dbo.Partner_University'), OBJECT_ID(N'dbo.PP_Interest'), OBJECT_ID(N'dbo.PP_Participates'), OBJECT_ID(N'dbo.Prerequisite'), OBJECT_ID(N'dbo.Professor_Visit'), OBJECT_ID(N'dbo.Program'), OBJECT_ID(N'dbo.Program_Field'), OBJECT_ID(N'dbo.Program_Participation'), OBJECT_ID(N'dbo.Project_Area'), OBJECT_ID(N'dbo.Project_Deadline'), OBJECT_ID(N'dbo.Project_Targets_Fund'), OBJECT_ID(N'dbo.Res_Agr_Area'), OBJECT_ID(N'dbo.Research_Agreement'), OBJECT_ID(N'dbo.Research_Area'), OBJECT_ID(N'dbo.Research_Output'), OBJECT_ID(N'dbo.Research_Project'), OBJECT_ID(N'dbo.Short_Program'), OBJECT_ID(N'dbo.Student'), OBJECT_ID(N'dbo.Student_Interest'), OBJECT_ID(N'dbo.Student_Skill'), OBJECT_ID(N'dbo.Thesis_Area'), OBJECT_ID(N'dbo.Thesis_Topic'), OBJECT_ID(N'dbo.Topic_Provider'), OBJECT_ID(N'dbo.Visit_Outcome'), OBJECT_ID(N'dbo.Funding_Opportunity'), OBJECT_ID(N'dbo.Person'))
               AND [type] IN (N'F', N'C')
                   AND [object_id] IN (SELECT [object_id]
                                       FROM   [sys].[check_constraints]
                                       WHERE  [is_not_trusted] <> 0
                                              AND [is_disabled] = 0
                                       UNION
                                       SELECT [object_id]
                                       FROM   [sys].[foreign_keys]
                                       WHERE  [is_not_trusted] <> 0
                                              AND [is_disabled] = 0);

DECLARE @schemaname AS NVARCHAR (256);

DECLARE @tablename AS NVARCHAR (256);

DECLARE @checkname AS NVARCHAR (256);

DECLARE @is_not_trusted AS INT;

DECLARE @statement AS NVARCHAR (1024);

BEGIN TRY
    OPEN tableconstraintnames;
    FETCH tableconstraintnames INTO @schemaname, @tablename, @checkname, @is_not_trusted;
    WHILE @@fetch_status = 0
        BEGIN
            PRINT N'Checking constraint: ' + @checkname + N' [' + @schemaname + N'].[' + @tablename + N']';
            SET @statement = N'ALTER TABLE [' + @schemaname + N'].[' + @tablename + N'] WITH ' + CASE @is_not_trusted WHEN 0 THEN N'CHECK' ELSE N'NOCHECK' END + N' CHECK CONSTRAINT [' + @checkname + N']';
            BEGIN TRY
                EXECUTE [sp_executesql] @statement;
            END TRY
            BEGIN CATCH
                INSERT  [#__checkStatus] ([Schema], [Table], [Constraint])
                VALUES                   (@schemaname, @tablename, @checkname);
            END CATCH
            FETCH tableconstraintnames INTO @schemaname, @tablename, @checkname, @is_not_trusted;
        END
END TRY
BEGIN CATCH
    PRINT ERROR_MESSAGE();
END CATCH

IF CURSOR_STATUS(N'LOCAL', N'tableconstraintnames') >= 0
    CLOSE tableconstraintnames;

IF CURSOR_STATUS(N'LOCAL', N'tableconstraintnames') = -1
    DEALLOCATE tableconstraintnames;

SELECT N'Constraint verification failed:' + [Schema] + N'.' + [Table] + N',' + [Constraint]
FROM   [#__checkStatus];

IF @@ROWCOUNT > 0
    BEGIN
        DROP TABLE [#__checkStatus];
        RAISERROR (N'An error occurred while verifying constraints', 16, 127);
    END

SET NOCOUNT OFF;

DROP TABLE [#__checkStatus];


GO
PRINT N'Update complete.';


GO