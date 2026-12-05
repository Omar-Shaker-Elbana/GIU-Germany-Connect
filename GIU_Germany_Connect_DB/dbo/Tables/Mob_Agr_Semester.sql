CREATE TABLE [dbo].[Mob_Agr_Semester] (
    [agreement_id] INT          NOT NULL,
    [semester]     VARCHAR (30) NOT NULL,
    PRIMARY KEY CLUSTERED ([agreement_id] ASC, [semester] ASC),
    FOREIGN KEY ([agreement_id]) REFERENCES [dbo].[Mobility_Agreement] ([agreement_id]) ON DELETE CASCADE
);


GO

