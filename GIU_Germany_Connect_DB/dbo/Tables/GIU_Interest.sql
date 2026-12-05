CREATE TABLE [dbo].[GIU_Interest] (
    [academic_id] INT NOT NULL,
    [area_id]     INT NOT NULL,
    PRIMARY KEY CLUSTERED ([academic_id] ASC, [area_id] ASC),
    FOREIGN KEY ([academic_id]) REFERENCES [dbo].[GIU_Academic] ([person_id]),
    FOREIGN KEY ([area_id]) REFERENCES [dbo].[Research_Area] ([area_id])
);


GO

