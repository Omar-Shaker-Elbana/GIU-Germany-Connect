CREATE TABLE [dbo].[GIU] (
    [uni_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([uni_id] ASC),
    FOREIGN KEY ([uni_id]) REFERENCES [dbo].[University] ([uni_id])
);


GO

