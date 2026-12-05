CREATE TABLE [dbo].[Mobility_Program] (
    [opp_id]         INT          NOT NULL,
    [mobility_type]  VARCHAR (50) NULL,
    [duration]       VARCHAR (50) NULL,
    [sending_uni_id] INT          NULL,
    [host_uni_id]    INT          NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC),
    CHECK ([sending_uni_id]<>[host_uni_id]),
    FOREIGN KEY ([host_uni_id]) REFERENCES [dbo].[University] ([uni_id]),
    FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]),
    FOREIGN KEY ([sending_uni_id]) REFERENCES [dbo].[University] ([uni_id])
);


GO

