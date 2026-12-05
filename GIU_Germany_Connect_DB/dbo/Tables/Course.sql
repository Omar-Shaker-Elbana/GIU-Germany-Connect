CREATE TABLE [dbo].[Course] (
    [course_id]    INT           IDENTITY (1, 1) NOT NULL,
    [code]         VARCHAR (20)  NULL,
    [title]        VARCHAR (150) NULL,
    [credit_hours] INT           NULL,
    [level]        INT           NULL,
    [program_id]   INT           NULL,
    PRIMARY KEY CLUSTERED ([course_id] ASC),
    CHECK ([credit_hours]>(0)),
    FOREIGN KEY ([program_id]) REFERENCES [dbo].[Program] ([program_id]),
    UNIQUE NONCLUSTERED ([code] ASC)
);


GO

