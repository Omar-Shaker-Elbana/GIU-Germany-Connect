CREATE TABLE [dbo].[Completed_Course] (
    [student_id] INT NOT NULL,
    [course_id]  INT NOT NULL,
    PRIMARY KEY CLUSTERED ([student_id] ASC, [course_id] ASC),
    FOREIGN KEY ([course_id]) REFERENCES [dbo].[Course] ([course_id]),
    FOREIGN KEY ([student_id]) REFERENCES [dbo].[Student] ([person_id])
);


GO

