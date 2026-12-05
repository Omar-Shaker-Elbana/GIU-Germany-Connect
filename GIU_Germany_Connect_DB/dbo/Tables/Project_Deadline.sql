CREATE TABLE [dbo].[Project_Deadline] (
    [project_id] INT  NOT NULL,
    [deadline]   DATE NOT NULL,
    PRIMARY KEY CLUSTERED ([project_id] ASC, [deadline] ASC),
    FOREIGN KEY ([project_id]) REFERENCES [dbo].[Research_Project] ([project_id]) ON DELETE CASCADE
);


GO

