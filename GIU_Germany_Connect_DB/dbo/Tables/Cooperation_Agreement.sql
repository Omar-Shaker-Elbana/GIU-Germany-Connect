CREATE TABLE [dbo].[Cooperation_Agreement] (
    [agreement_id]   INT           IDENTITY (1, 1) NOT NULL,
    [title]          VARCHAR (200) NULL,
    [scope]          VARCHAR (500) NULL,
    [start_date]     DATE          NOT NULL,
    [end_date]       DATE          NOT NULL,
    [status]         VARCHAR (30)  NULL,
    [partner_uni_id] INT           NOT NULL,
    [coordinator_id] INT           NULL,
    PRIMARY KEY CLUSTERED ([agreement_id] ASC),
    CHECK ([end_date]>=[start_date]),
    FOREIGN KEY ([coordinator_id]) REFERENCES [dbo].[GIU_Academic] ([person_id]),
    FOREIGN KEY ([partner_uni_id]) REFERENCES [dbo].[Partner_University] ([uni_id])
);


GO

