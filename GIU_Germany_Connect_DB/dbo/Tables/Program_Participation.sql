CREATE TABLE [dbo].[Program_Participation] (
    [part_id]        INT          NOT NULL,
    [payment_status] VARCHAR (50) NULL,
    [visa_status]    VARCHAR (50) NULL,
    [travel_status]  VARCHAR (50) NULL,
    PRIMARY KEY CLUSTERED ([part_id] ASC),
    FOREIGN KEY ([part_id]) REFERENCES [dbo].[Participation] ([part_id])
);


GO

