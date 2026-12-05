CREATE TABLE [dbo].[Program_Field] (
    [program_id] INT NOT NULL,
    [field_id]   INT NOT NULL,
    PRIMARY KEY CLUSTERED ([program_id] ASC, [field_id] ASC),
    FOREIGN KEY ([field_id]) REFERENCES [dbo].[Field] ([field_id]),
    FOREIGN KEY ([program_id]) REFERENCES [dbo].[Program] ([program_id])
);


GO

