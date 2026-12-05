CREATE TABLE [dbo].[Course_Equivalency] (
    [part_id]             INT            NOT NULL,
    [host_course_title]   VARCHAR (150)  NOT NULL,
    [host_credits]        DECIMAL (4, 1) NULL,
    [transferred_credits] DECIMAL (4, 1) NULL,
    [approval_status]     VARCHAR (50)   NULL,
    [giu_course_id]       INT            NULL,
    PRIMARY KEY CLUSTERED ([part_id] ASC, [host_course_title] ASC),
    FOREIGN KEY ([giu_course_id]) REFERENCES [dbo].[Course] ([course_id]),
    FOREIGN KEY ([part_id]) REFERENCES [dbo].[Mobility] ([part_id])
);


GO

