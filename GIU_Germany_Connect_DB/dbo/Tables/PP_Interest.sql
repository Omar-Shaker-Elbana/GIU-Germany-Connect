CREATE TABLE [dbo].[PP_Interest] (
    [partner_prof_id] INT NOT NULL,
    [area_id]         INT NOT NULL,
    PRIMARY KEY CLUSTERED ([partner_prof_id] ASC, [area_id] ASC),
    FOREIGN KEY ([area_id]) REFERENCES [dbo].[Research_Area] ([area_id]),
    FOREIGN KEY ([partner_prof_id]) REFERENCES [dbo].[Partner_Professor] ([person_id])
);


GO

