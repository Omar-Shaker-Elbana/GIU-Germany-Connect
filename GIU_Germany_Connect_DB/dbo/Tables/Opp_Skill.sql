CREATE TABLE [dbo].[Opp_Skill] (
    [opp_id]   INT NOT NULL,
    [skill_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC, [skill_id] ASC),
    FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]),
    FOREIGN KEY ([skill_id]) REFERENCES [dbo].[Skill] ([skill_id])
);


GO

