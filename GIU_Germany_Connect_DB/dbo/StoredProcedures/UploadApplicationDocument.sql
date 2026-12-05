
CREATE PROCEDURE UploadApplicationDocument
    @app_id int, @doc_type varchar(50), @file_ref varchar(300)
AS
BEGIN
    INSERT INTO Application_Document (app_id, doc_type, file_ref, upload_date)
    VALUES (@app_id, @doc_type, @file_ref, GETDATE());
    PRINT 'Application document uploaded successfully.';
END;

GO

