CREATE TABLE [dbo].[Project_Targets_Fund] (
    [project_id] INT NOT NULL,
    [fund_id]    INT NOT NULL,
    PRIMARY KEY CLUSTERED ([project_id] ASC, [fund_id] ASC),
    FOREIGN KEY ([fund_id]) REFERENCES [dbo].[Funding_Opportunity] ([fund_id]),
    FOREIGN KEY ([project_id]) REFERENCES [dbo].[Research_Project] ([project_id])
);


GO

