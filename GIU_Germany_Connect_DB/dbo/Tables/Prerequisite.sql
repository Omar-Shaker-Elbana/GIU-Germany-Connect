CREATE TABLE [dbo].[Prerequisite] (
    [course_id]        INT NOT NULL,
    [prereq_course_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([course_id] ASC, [prereq_course_id] ASC),
    CHECK ([course_id]<>[prereq_course_id]),
    FOREIGN KEY ([course_id]) REFERENCES [dbo].[Course] ([course_id]),
    FOREIGN KEY ([prereq_course_id]) REFERENCES [dbo].[Course] ([course_id])
);


GO

