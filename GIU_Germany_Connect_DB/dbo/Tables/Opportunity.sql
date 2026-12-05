CREATE TABLE [dbo].[Opportunity] (
    [opp_id]            INT            IDENTITY (1, 1) NOT NULL,
    [title]             VARCHAR (200)  NOT NULL,
    [description]       VARCHAR (1000) NULL,
    [type]              VARCHAR (50)   NULL,
    [status]            VARCHAR (30)   NOT NULL,
    [app_open_date]     DATE           NOT NULL,
    [app_close_date]    DATE           NOT NULL,
    [capacity]          INT            NULL,
    [location_mode]     VARCHAR (100)  NULL,
    [agreement_id]      INT            NULL,
    [offered_by_rep_id] INT            NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC),
    CHECK ([app_close_date]>=[app_open_date]),
    CHECK ([capacity]>(0)),
    FOREIGN KEY ([agreement_id]) REFERENCES [dbo].[Cooperation_Agreement] ([agreement_id]),
    FOREIGN KEY ([offered_by_rep_id]) REFERENCES [dbo].[Company_Rep] ([person_id])
);


GO

