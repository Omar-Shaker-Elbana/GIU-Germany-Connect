CREATE TABLE [dbo].[Application_Document] (
    [app_id]      INT           NOT NULL,
    [doc_type]    VARCHAR (50)  NOT NULL,
    [file_ref]    VARCHAR (300) NULL,
    [upload_date] DATE          NULL,
    PRIMARY KEY CLUSTERED ([app_id] ASC, [doc_type] ASC),
    FOREIGN KEY ([app_id]) REFERENCES [dbo].[Application] ([app_id]) ON DELETE CASCADE
);


GO

