CREATE TABLE [dbo].[Research_Agreement] (
    [agreement_id]      INT           NOT NULL,
    [ip_terms]          VARCHAR (500) NULL,
    [funding_framework] VARCHAR (300) NULL,
    PRIMARY KEY CLUSTERED ([agreement_id] ASC),
    FOREIGN KEY ([agreement_id]) REFERENCES [dbo].[Cooperation_Agreement] ([agreement_id])
);


GO

