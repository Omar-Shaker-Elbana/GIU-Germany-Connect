CREATE TABLE [dbo].[GIU_Academic] (
    [person_id]     INT          NOT NULL,
    [academic_rank] VARCHAR (50) NULL,
    [dept_id]       INT          NULL,
    PRIMARY KEY CLUSTERED ([person_id] ASC),
    FOREIGN KEY ([person_id]) REFERENCES [dbo].[Person] ([person_id]),
    CONSTRAINT [FK_GIU_Academic_dept_id] FOREIGN KEY ([dept_id]) REFERENCES [dbo].[Department] ([dept_id])
);


GO

