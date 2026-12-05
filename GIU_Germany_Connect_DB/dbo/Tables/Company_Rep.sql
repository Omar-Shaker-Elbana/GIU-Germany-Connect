CREATE TABLE [dbo].[Company_Rep] (
    [person_id]    INT           NOT NULL,
    [company_name] VARCHAR (150) NULL,
    [sector]       VARCHAR (100) NULL,
    [position]     VARCHAR (100) NULL,
    [location]     VARCHAR (100) NULL,
    PRIMARY KEY CLUSTERED ([person_id] ASC),
    FOREIGN KEY ([person_id]) REFERENCES [dbo].[Person] ([person_id])
);


GO

