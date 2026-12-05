CREATE TABLE [dbo].[Professor_Visit] (
    [visit_id]          INT            IDENTITY (1, 1) NOT NULL,
    [start_date]        DATE           NULL,
    [end_date]          DATE           NULL,
    [purpose]           VARCHAR (300)  NULL,
    [travel_arr]        VARCHAR (300)  NULL,
    [accommodation_arr] VARCHAR (300)  NULL,
    [status]            VARCHAR (50)   NULL,
    [follow_up_report]  VARCHAR (1000) NULL,
    [partner_prof_id]   INT            NULL,
    [host_faculty_id]   INT            NULL,
    [coordinator_id]    INT            NULL,
    [agreement_id]      INT            NULL,
    PRIMARY KEY CLUSTERED ([visit_id] ASC),
    CHECK ([end_date]>=[start_date]),
    FOREIGN KEY ([agreement_id]) REFERENCES [dbo].[Cooperation_Agreement] ([agreement_id]),
    FOREIGN KEY ([coordinator_id]) REFERENCES [dbo].[GIU_Academic] ([person_id]),
    FOREIGN KEY ([host_faculty_id]) REFERENCES [dbo].[Faculty] ([faculty_id]),
    FOREIGN KEY ([partner_prof_id]) REFERENCES [dbo].[Partner_Professor] ([person_id])
);


GO

