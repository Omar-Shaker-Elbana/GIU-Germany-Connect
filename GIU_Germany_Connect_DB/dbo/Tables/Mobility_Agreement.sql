CREATE TABLE [dbo].[Mobility_Agreement] (
    [agreement_id]        INT           NOT NULL,
    [exchange_terms]      VARCHAR (500) NULL,
    [double_degree_terms] VARCHAR (500) NULL,
    [seat_quota]          INT           NULL,
    [tuition_arrangement] VARCHAR (300) NULL,
    PRIMARY KEY CLUSTERED ([agreement_id] ASC),
    CHECK ([seat_quota]>=(0)),
    FOREIGN KEY ([agreement_id]) REFERENCES [dbo].[Cooperation_Agreement] ([agreement_id])
);


GO

