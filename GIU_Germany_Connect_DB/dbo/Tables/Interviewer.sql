CREATE TABLE [dbo].[Interviewer] (
    [interviewer_id] INT          IDENTITY (1, 1) NOT NULL,
    [role]           VARCHAR (50) NULL,
    [person_id]      INT          NULL,
    PRIMARY KEY CLUSTERED ([interviewer_id] ASC),
    FOREIGN KEY ([person_id]) REFERENCES [dbo].[Person] ([person_id]),
    UNIQUE NONCLUSTERED ([person_id] ASC)
);


GO

