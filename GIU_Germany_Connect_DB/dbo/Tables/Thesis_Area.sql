CREATE TABLE [dbo].[Thesis_Area] (
    [opp_id]  INT NOT NULL,
    [area_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC, [area_id] ASC),
    FOREIGN KEY ([area_id]) REFERENCES [dbo].[Research_Area] ([area_id]),
    FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Thesis_Topic] ([opp_id])
);


GO

