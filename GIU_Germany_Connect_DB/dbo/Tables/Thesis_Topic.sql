CREATE TABLE [dbo].[Thesis_Topic] (
    [opp_id]             INT           NOT NULL,
    [expected_outcomes]  VARCHAR (500) NULL,
    [funding_info]       VARCHAR (300) NULL,
    [travel_info]        VARCHAR (300) NULL,
    [accommodation_info] VARCHAR (300) NULL,
    [provider_id]        INT           NULL,
    [supervisor_id]      INT           NULL,
    [co_supervisor_id]   INT           NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC),
    FOREIGN KEY ([co_supervisor_id]) REFERENCES [dbo].[Partner_Professor] ([person_id]),
    FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]),
    FOREIGN KEY ([provider_id]) REFERENCES [dbo].[Topic_Provider] ([person_id]),
    FOREIGN KEY ([supervisor_id]) REFERENCES [dbo].[GIU_Academic] ([person_id])
);


GO

