CREATE TABLE [dbo].[Interview] (
    [interview_id]  INT           IDENTITY (1, 1) NOT NULL,
    [date]          DATE          NULL,
    [time]          TIME (7)      NULL,
    [location_mode] VARCHAR (50)  NULL,
    [outcome]       VARCHAR (255) NULL,
    [notes]         VARCHAR (500) NULL,
    [app_id]        INT           NOT NULL,
    PRIMARY KEY CLUSTERED ([interview_id] ASC),
    FOREIGN KEY ([app_id]) REFERENCES [dbo].[Application] ([app_id])
);


GO

