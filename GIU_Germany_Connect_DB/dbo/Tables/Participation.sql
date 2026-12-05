CREATE TABLE [dbo].[Participation] (
    [part_id]    INT          IDENTITY (1, 1) NOT NULL,
    [status]     VARCHAR (50) NULL,
    [start_date] DATE         NULL,
    [end_date]   DATE         NULL,
    [app_id]     INT          NOT NULL,
    PRIMARY KEY CLUSTERED ([part_id] ASC),
    CHECK ([end_date]>=[start_date]),
    FOREIGN KEY ([app_id]) REFERENCES [dbo].[Application] ([app_id]),
    UNIQUE NONCLUSTERED ([app_id] ASC)
);


GO

