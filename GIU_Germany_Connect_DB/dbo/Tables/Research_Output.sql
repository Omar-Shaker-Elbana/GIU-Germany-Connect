CREATE TABLE [dbo].[Research_Output] (
    [output_id]  INT           IDENTITY (1, 1) NOT NULL,
    [type]       VARCHAR (50)  NULL,
    [title]      VARCHAR (200) NULL,
    [date]       DATE          NULL,
    [reference]  VARCHAR (255) NULL,
    [status]     VARCHAR (50)  NULL,
    [project_id] INT           NULL,
    PRIMARY KEY CLUSTERED ([output_id] ASC),
    FOREIGN KEY ([project_id]) REFERENCES [dbo].[Research_Project] ([project_id])
);


GO

