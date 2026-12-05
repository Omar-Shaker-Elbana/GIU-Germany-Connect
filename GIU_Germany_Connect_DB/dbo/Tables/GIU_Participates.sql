CREATE TABLE [dbo].[GIU_Participates] (
    [academic_id] INT          NOT NULL,
    [project_id]  INT          NOT NULL,
    [role]        VARCHAR (50) NULL,
    PRIMARY KEY CLUSTERED ([academic_id] ASC, [project_id] ASC),
    FOREIGN KEY ([academic_id]) REFERENCES [dbo].[GIU_Academic] ([person_id]),
    FOREIGN KEY ([project_id]) REFERENCES [dbo].[Research_Project] ([project_id])
);


GO

