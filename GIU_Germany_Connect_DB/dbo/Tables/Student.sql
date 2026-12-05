CREATE TABLE [dbo].[Student] (
    [person_id]        INT            NOT NULL,
    [student_no]       VARCHAR (20)   NULL,
    [current_semester] INT            NULL,
    [gpa]              DECIMAL (3, 2) NULL,
    [language_level]   VARCHAR (30)   NULL,
    [cv]               VARCHAR (300)  NULL,
    [program_id]       INT            NULL,
    PRIMARY KEY CLUSTERED ([person_id] ASC),
    CHECK ([current_semester]>=(1)),
    CHECK ([gpa]>=(0) AND [gpa]<=(5)),
    FOREIGN KEY ([person_id]) REFERENCES [dbo].[Person] ([person_id]),
    CONSTRAINT [FK_Student_program_id] FOREIGN KEY ([program_id]) REFERENCES [dbo].[Program] ([program_id]),
    UNIQUE NONCLUSTERED ([student_no] ASC)
);


GO

