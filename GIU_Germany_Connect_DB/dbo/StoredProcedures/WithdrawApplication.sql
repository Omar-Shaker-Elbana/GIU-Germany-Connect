
CREATE PROCEDURE dbo.WithdrawApplication
    @app_id INT, @student_id INT
AS
BEGIN
    SET NOCOUNT ON;

    IF (SELECT COUNT(*) FROM Application
        WHERE app_id = @app_id AND student_id = @student_id AND status = 'Pending') = 0
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Cannot withdraw application. It was not found or is no longer pending.' AS Message;
    END
    ELSE
    BEGIN
        UPDATE Application
        SET status = 'Withdrawn'
        WHERE app_id = @app_id AND student_id = @student_id;
        SELECT CAST(1 AS bit) AS Success, 'Application withdrawn successfully.' AS Message;
    END
END;

GO

