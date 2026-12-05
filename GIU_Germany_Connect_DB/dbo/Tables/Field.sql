CREATE TABLE [dbo].[Field] (
    [field_id]    INT           IDENTITY (1, 1) NOT NULL,
    [name]        VARCHAR (100) NULL,
    [description] VARCHAR (500) NULL,
    PRIMARY KEY CLUSTERED ([field_id] ASC)
);


GO

