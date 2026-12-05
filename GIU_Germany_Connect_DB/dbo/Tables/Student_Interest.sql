CREATE TABLE [dbo].[Student_Interest] (
    [person_id] INT           NOT NULL,
    [interest]  VARCHAR (100) NOT NULL,
    PRIMARY KEY CLUSTERED ([person_id] ASC, [interest] ASC),
    FOREIGN KEY ([person_id]) REFERENCES [dbo].[Student] ([person_id]) ON DELETE CASCADE
);


GO

