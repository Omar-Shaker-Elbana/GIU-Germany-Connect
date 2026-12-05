CREATE TABLE [dbo].[Faculty] (
    [faculty_id]  INT           IDENTITY (1, 1) NOT NULL,
    [name]        VARCHAR (150) NULL,
    [description] VARCHAR (500) NULL,
    PRIMARY KEY CLUSTERED ([faculty_id] ASC)
);


GO

