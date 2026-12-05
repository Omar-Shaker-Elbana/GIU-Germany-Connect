CREATE TABLE [dbo].[Opp_Relevant_Date] (
    [opp_id]        INT  NOT NULL,
    [relevant_date] DATE NOT NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC, [relevant_date] ASC),
    FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]) ON DELETE CASCADE
);


GO

