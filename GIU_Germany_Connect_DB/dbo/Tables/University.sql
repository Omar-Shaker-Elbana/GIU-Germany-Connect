CREATE TABLE [dbo].[University] (
    [uni_id]      INT           IDENTITY (1, 1) NOT NULL,
    [name]        VARCHAR (150) NULL,
    [country]     VARCHAR (60)  NULL,
    [city]        VARCHAR (60)  NULL,
    [description] VARCHAR (500) NULL,
    PRIMARY KEY CLUSTERED ([uni_id] ASC)
);


GO

