CREATE TABLE [dbo].[Project_Area] (
    [project_id] INT NOT NULL,
    [area_id]    INT NOT NULL,
    PRIMARY KEY CLUSTERED ([project_id] ASC, [area_id] ASC),
    FOREIGN KEY ([area_id]) REFERENCES [dbo].[Research_Area] ([area_id]),
    FOREIGN KEY ([project_id]) REFERENCES [dbo].[Research_Project] ([project_id])
);


GO

