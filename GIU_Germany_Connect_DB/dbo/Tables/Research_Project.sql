CREATE TABLE [dbo].[Research_Project] (
    [project_id]       INT            IDENTITY (1, 1) NOT NULL,
    [title]            VARCHAR (200)  NULL,
    [description]      VARCHAR (1000) NULL,
    [status]           VARCHAR (20)   NULL,
    [start_date]       DATE           NULL,
    [end_date]         DATE           NULL,
    [res_agreement_id] INT            NULL,
    PRIMARY KEY CLUSTERED ([project_id] ASC),
    CHECK ([end_date]>=[start_date]),
    FOREIGN KEY ([res_agreement_id]) REFERENCES [dbo].[Research_Agreement] ([agreement_id])
);


GO

