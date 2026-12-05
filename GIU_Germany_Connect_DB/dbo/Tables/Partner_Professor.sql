CREATE TABLE [dbo].[Partner_Professor] (
    [person_id] INT          NOT NULL,
    [title]     VARCHAR (50) NULL,
    [pdept_id]  INT          NULL,
    PRIMARY KEY CLUSTERED ([person_id] ASC),
    FOREIGN KEY ([person_id]) REFERENCES [dbo].[Person] ([person_id]),
    CONSTRAINT [FK_Partner_Professor_pdept_id] FOREIGN KEY ([pdept_id]) REFERENCES [dbo].[Partner_Department] ([pdept_id])
);


GO

