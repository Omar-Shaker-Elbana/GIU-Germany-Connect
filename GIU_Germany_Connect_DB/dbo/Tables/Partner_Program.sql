CREATE TABLE [dbo].[Partner_Program] (
    [pprog_id]     INT           IDENTITY (1, 1) NOT NULL,
    [name]         VARCHAR (150) NULL,
    [degree_level] VARCHAR (50)  NULL,
    [description]  VARCHAR (500) NULL,
    [pdept_id]     INT           NULL,
    PRIMARY KEY CLUSTERED ([pprog_id] ASC),
    FOREIGN KEY ([pdept_id]) REFERENCES [dbo].[Partner_Department] ([pdept_id])
);


GO

