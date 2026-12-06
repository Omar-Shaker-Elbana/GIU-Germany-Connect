CREATE TABLE [dbo].[System_Admin] (
    [person_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([person_id] ASC),
    CONSTRAINT [FK_System_Admin_Person] FOREIGN KEY ([person_id]) REFERENCES [dbo].[Person] ([person_id])
);

GO
