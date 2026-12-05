CREATE TABLE [dbo].[Research_Area] (
    [area_id]     INT           IDENTITY (1, 1) NOT NULL,
    [name]        VARCHAR (150) NULL,
    [description] VARCHAR (500) NULL,
    [field_id]    INT           NULL,
    PRIMARY KEY CLUSTERED ([area_id] ASC),
    FOREIGN KEY ([field_id]) REFERENCES [dbo].[Field] ([field_id])
);


GO

