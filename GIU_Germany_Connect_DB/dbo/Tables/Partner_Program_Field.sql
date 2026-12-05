CREATE TABLE [dbo].[Partner_Program_Field] (
    [pprog_id] INT NOT NULL,
    [field_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([pprog_id] ASC, [field_id] ASC),
    FOREIGN KEY ([field_id]) REFERENCES [dbo].[Field] ([field_id]),
    FOREIGN KEY ([pprog_id]) REFERENCES [dbo].[Partner_Program] ([pprog_id])
);


GO

