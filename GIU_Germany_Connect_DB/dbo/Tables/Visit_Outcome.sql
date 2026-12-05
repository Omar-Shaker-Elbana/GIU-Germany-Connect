CREATE TABLE [dbo].[Visit_Outcome] (
    [visit_id] INT           NOT NULL,
    [outcome]  VARCHAR (255) NOT NULL,
    PRIMARY KEY CLUSTERED ([visit_id] ASC, [outcome] ASC),
    FOREIGN KEY ([visit_id]) REFERENCES [dbo].[Professor_Visit] ([visit_id]) ON DELETE CASCADE
);


GO

