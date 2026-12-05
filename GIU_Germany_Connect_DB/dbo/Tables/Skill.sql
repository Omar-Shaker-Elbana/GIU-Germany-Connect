CREATE TABLE [dbo].[Skill] (
    [skill_id]    INT           IDENTITY (1, 1) NOT NULL,
    [name]        VARCHAR (100) NULL,
    [category]    VARCHAR (50)  NULL,
    [description] VARCHAR (500) NULL,
    PRIMARY KEY CLUSTERED ([skill_id] ASC)
);


GO

