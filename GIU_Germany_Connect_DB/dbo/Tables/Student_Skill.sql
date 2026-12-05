CREATE TABLE [dbo].[Student_Skill] (
    [student_id] INT NOT NULL,
    [skill_id]   INT NOT NULL,
    PRIMARY KEY CLUSTERED ([student_id] ASC, [skill_id] ASC),
    FOREIGN KEY ([skill_id]) REFERENCES [dbo].[Skill] ([skill_id]),
    FOREIGN KEY ([student_id]) REFERENCES [dbo].[Student] ([person_id])
);


GO

