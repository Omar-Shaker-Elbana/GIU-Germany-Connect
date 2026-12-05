CREATE TABLE [dbo].[Partner_Department] (
    [pdept_id]       INT           IDENTITY (1, 1) NOT NULL,
    [name]           VARCHAR (150) NULL,
    [description]    VARCHAR (500) NULL,
    [partner_uni_id] INT           NULL,
    PRIMARY KEY CLUSTERED ([pdept_id] ASC),
    FOREIGN KEY ([partner_uni_id]) REFERENCES [dbo].[Partner_University] ([uni_id])
);


GO

