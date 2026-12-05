CREATE TABLE [dbo].[Fund_Supports_Mobility] (
    [fund_id] INT NOT NULL,
    [part_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([fund_id] ASC, [part_id] ASC),
    FOREIGN KEY ([fund_id]) REFERENCES [dbo].[Funding_Opportunity] ([fund_id]),
    FOREIGN KEY ([part_id]) REFERENCES [dbo].[Mobility] ([part_id])
);


GO

