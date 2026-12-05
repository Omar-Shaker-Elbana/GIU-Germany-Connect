CREATE TABLE [dbo].[Partner_University] (
    [uni_id]             INT           NOT NULL,
    [partnership_status] VARCHAR (50)  NULL,
    [contact_info]       VARCHAR (300) NULL,
    PRIMARY KEY CLUSTERED ([uni_id] ASC),
    FOREIGN KEY ([uni_id]) REFERENCES [dbo].[University] ([uni_id])
);


GO

