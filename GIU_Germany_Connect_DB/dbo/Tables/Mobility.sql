CREATE TABLE [dbo].[Mobility] (
    [part_id]           INT           NOT NULL,
    [pre_travel_status] VARCHAR (50)  NULL,
    [during_status]     VARCHAR (50)  NULL,
    [post_status]       VARCHAR (50)  NULL,
    [final_outcome]     VARCHAR (300) NULL,
    [host_uni_id]       INT           NULL,
    PRIMARY KEY CLUSTERED ([part_id] ASC),
    FOREIGN KEY ([host_uni_id]) REFERENCES [dbo].[University] ([uni_id]),
    FOREIGN KEY ([part_id]) REFERENCES [dbo].[Participation] ([part_id])
);


GO

