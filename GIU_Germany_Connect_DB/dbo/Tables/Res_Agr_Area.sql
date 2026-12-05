CREATE TABLE [dbo].[Res_Agr_Area] (
    [agreement_id] INT NOT NULL,
    [area_id]      INT NOT NULL,
    PRIMARY KEY CLUSTERED ([agreement_id] ASC, [area_id] ASC),
    FOREIGN KEY ([agreement_id]) REFERENCES [dbo].[Research_Agreement] ([agreement_id]),
    FOREIGN KEY ([area_id]) REFERENCES [dbo].[Research_Area] ([area_id])
);


GO

