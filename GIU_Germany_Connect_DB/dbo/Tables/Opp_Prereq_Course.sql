CREATE TABLE [dbo].[Opp_Prereq_Course] (
    [opp_id]    INT NOT NULL,
    [course_id] INT NOT NULL,
    PRIMARY KEY CLUSTERED ([opp_id] ASC, [course_id] ASC),
    FOREIGN KEY ([course_id]) REFERENCES [dbo].[Course] ([course_id]),
    FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id])
);


GO

