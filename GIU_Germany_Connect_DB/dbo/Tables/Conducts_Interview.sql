CREATE TABLE [dbo].[Conducts_Interview] (
    [interviewer_id] INT NOT NULL,
    [interview_id]   INT NOT NULL,
    PRIMARY KEY CLUSTERED ([interviewer_id] ASC, [interview_id] ASC),
    FOREIGN KEY ([interview_id]) REFERENCES [dbo].[Interview] ([interview_id]),
    FOREIGN KEY ([interviewer_id]) REFERENCES [dbo].[Interviewer] ([interviewer_id])
);


GO

