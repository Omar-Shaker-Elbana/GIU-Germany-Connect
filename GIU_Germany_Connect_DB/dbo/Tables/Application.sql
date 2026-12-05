CREATE TABLE [dbo].[Application] (
    [app_id]        INT           IDENTITY (1, 1) NOT NULL,
    [app_date]      DATE          DEFAULT (getdate()) NULL,
    [status]        VARCHAR (50)  NULL,
    [decision_date] DATE          NULL,
    [info]          VARCHAR (500) NULL,
    [student_id]    INT           NOT NULL,
    [opp_id]        INT           NOT NULL,
    PRIMARY KEY CLUSTERED ([app_id] ASC),
    CHECK ([decision_date]>=[app_date]),
    FOREIGN KEY ([opp_id]) REFERENCES [dbo].[Opportunity] ([opp_id]),
    FOREIGN KEY ([student_id]) REFERENCES [dbo].[Student] ([person_id]),
    UNIQUE NONCLUSTERED ([student_id] ASC, [opp_id] ASC)
);


GO

