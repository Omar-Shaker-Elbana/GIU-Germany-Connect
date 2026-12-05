CREATE TABLE [dbo].[Short_Program] (
    [opp_id]               INT           NOT NULL,
    [duration]             VARCHAR (50)  NULL,
    [location]             VARCHAR (100) NULL,
    [hosting_arrangements] VARCHAR (300) NULL,
    [host_uni_id]          INT           NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC),
    FOREIGN KEY ([host_uni_id]) REFERENCES [dbo].[University] ([uni_id]),
    FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id])
);


GO

