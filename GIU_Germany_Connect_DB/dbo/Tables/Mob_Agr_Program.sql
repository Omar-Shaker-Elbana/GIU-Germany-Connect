CREATE TABLE [dbo].[Mob_Agr_Program] (
    [agreement_id] INT NOT NULL,
    [program_id]   INT NOT NULL,
    PRIMARY KEY CLUSTERED ([agreement_id] ASC, [program_id] ASC),
    FOREIGN KEY ([agreement_id]) REFERENCES [dbo].[Mobility_Agreement] ([agreement_id]),
    FOREIGN KEY ([program_id]) REFERENCES [dbo].[Program] ([program_id])
);


GO

