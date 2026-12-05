CREATE TABLE [dbo].[PP_Participates] (
    [partner_prof_id] INT          NOT NULL,
    [project_id]      INT          NOT NULL,
    [role]            VARCHAR (50) NULL,
    PRIMARY KEY CLUSTERED ([partner_prof_id] ASC, [project_id] ASC),
    FOREIGN KEY ([partner_prof_id]) REFERENCES [dbo].[Partner_Professor] ([person_id]),
    FOREIGN KEY ([project_id]) REFERENCES [dbo].[Research_Project] ([project_id])
);


GO

