CREATE TABLE [dbo].[Opp_Language_Req] (
    [opp_id]       INT          NOT NULL,
    [language_req] VARCHAR (50) NOT NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC, [language_req] ASC),
    FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]) ON DELETE CASCADE
);


GO

