CREATE TABLE [dbo].[General_MoU] (
    [agreement_id]  INT           NOT NULL,
    [intent]        VARCHAR (500) NULL,
    [collab_scope]  VARCHAR (500) NULL,
    [renewal_terms] VARCHAR (300) NULL,
    PRIMARY KEY CLUSTERED ([agreement_id] ASC),
    FOREIGN KEY ([agreement_id]) REFERENCES [dbo].[Cooperation_Agreement] ([agreement_id])
);


GO

