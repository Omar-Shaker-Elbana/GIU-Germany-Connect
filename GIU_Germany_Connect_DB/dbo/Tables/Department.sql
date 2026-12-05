CREATE TABLE [dbo].[Department] (
    [dept_id]     INT           IDENTITY (1, 1) NOT NULL,
    [name]        VARCHAR (150) NULL,
    [description] VARCHAR (500) NULL,
    [faculty_id]  INT           NULL,
    PRIMARY KEY CLUSTERED ([dept_id] ASC),
    FOREIGN KEY ([faculty_id]) REFERENCES [dbo].[Faculty] ([faculty_id])
);


GO

