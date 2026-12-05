CREATE TABLE [dbo].[Notification] (
    [notif_id]     INT           IDENTITY (1, 1) NOT NULL,
    [message]      VARCHAR (500) NULL,
    [timestamp]    DATETIME      DEFAULT (getdate()) NULL,
    [category]     VARCHAR (50)  NULL,
    [urgency]      VARCHAR (20)  NULL,
    [read_status]  VARCHAR (10)  DEFAULT ('Unread') NULL,
    [recipient_id] INT           NULL,
    PRIMARY KEY CLUSTERED ([notif_id] ASC),
    CHECK ([read_status]='Unread' OR [read_status]='Read'),
    CHECK ([urgency]='High' OR [urgency]='Medium' OR [urgency]='Low'),
    FOREIGN KEY ([recipient_id]) REFERENCES [dbo].[Person] ([person_id])
);


GO

