-- Schema additions for General Component (login/registration/admin)
IF COL_LENGTH('dbo.Person', 'password') IS NULL
    ALTER TABLE dbo.Person ADD [password] VARCHAR(100) NULL;
GO

IF COL_LENGTH('dbo.Person', 'profile_picture') IS NULL
    ALTER TABLE dbo.Person ADD [profile_picture] VARCHAR(500) NULL;
GO

IF OBJECT_ID('dbo.System_Admin', 'U') IS NULL
BEGIN
    CREATE TABLE [dbo].[System_Admin] (
        [person_id] INT NOT NULL,
        PRIMARY KEY CLUSTERED ([person_id] ASC),
        CONSTRAINT [FK_System_Admin_Person] FOREIGN KEY ([person_id]) REFERENCES [dbo].[Person] ([person_id])
    );
END
GO
