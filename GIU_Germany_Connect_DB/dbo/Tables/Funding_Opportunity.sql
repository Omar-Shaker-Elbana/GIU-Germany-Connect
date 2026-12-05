CREATE TABLE [dbo].[Funding_Opportunity] (
    [fund_id]                INT             IDENTITY (1, 1) NOT NULL,
    [name]                   VARCHAR (100)   NULL,
    [agency]                 VARCHAR (100)   NULL,
    [type]                   VARCHAR (50)    NULL,
    [amount]                 DECIMAL (15, 2) NULL,
    [deadline]               DATE            NULL,
    [eligibility_conditions] VARCHAR (255)   NULL,
    [status]                 VARCHAR (50)    NULL,
    PRIMARY KEY CLUSTERED ([fund_id] ASC),
    CHECK ([amount]>=(0))
);


GO

