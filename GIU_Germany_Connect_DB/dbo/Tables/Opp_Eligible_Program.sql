CREATE TABLE [dbo].[Opp_Eligible_Program] (
    [opp_id]     INT NOT NULL,
    [program_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC, [program_id] ASC),
    FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]),
    FOREIGN KEY ([program_id]) REFERENCES [dbo].[Program] ([program_id])
);


GO

