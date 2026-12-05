CREATE TABLE [dbo].[Topic_Provider] (
    [person_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([person_id] ASC),
    FOREIGN KEY ([person_id]) REFERENCES [dbo].[Person] ([person_id])
);


GO

