CREATE TABLE [dbo].[Person] (
    [person_id]      INT           IDENTITY (1, 1) NOT NULL,
    [full_name]      VARCHAR (150) NOT NULL,
    [email]          VARCHAR (150) NOT NULL,
    [phone]          VARCHAR (30)  NULL,
    [account_status] VARCHAR (20)  DEFAULT ('Active') NULL,
    [password]       VARCHAR (100) NULL,
    [profile_picture] VARCHAR (500) NULL,
    PRIMARY KEY CLUSTERED ([person_id] ASC),
    CHECK ([account_status]='Suspended' OR [account_status]='Inactive' OR [account_status]='Active'),
    UNIQUE NONCLUSTERED ([email] ASC)
);


GO

