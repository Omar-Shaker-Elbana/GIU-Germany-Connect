CREATE TABLE [dbo].[Program] (
    [program_id]         INT           IDENTITY (1, 1) NOT NULL,
    [name]               VARCHAR (150) NULL,
    [degree_level]       VARCHAR (50)  NULL,
    [total_credit_hours] INT           NULL,
    [description]        VARCHAR (500) NULL,
    [dept_id]            INT           NULL,
    PRIMARY KEY CLUSTERED ([program_id] ASC),
    FOREIGN KEY ([dept_id]) REFERENCES [dbo].[Department] ([dept_id])
);


GO

