CREATE TABLE [dbo].[Agenda_Item] (
    [visit_id]      INT           NOT NULL,
    [seq_no]        INT           NOT NULL,
    [activity_type] VARCHAR (50)  NULL,
    [title]         VARCHAR (200) NULL,
    [date_time]     DATETIME      NULL,
    [location]      VARCHAR (100) NULL,
    [audience]      VARCHAR (100) NULL,
    PRIMARY KEY CLUSTERED ([visit_id] ASC, [seq_no] ASC),
    FOREIGN KEY ([visit_id]) REFERENCES [dbo].[Professor_Visit] ([visit_id]) ON DELETE CASCADE
);


GO

