CREATE TABLE [dbo].[Opp_Field] (
    [opp_id]   INT NOT NULL,
    [field_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC, [field_id] ASC),
    FOREIGN KEY ([field_id]) REFERENCES [dbo].[Field] ([field_id]),
    FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id])
);


GO

