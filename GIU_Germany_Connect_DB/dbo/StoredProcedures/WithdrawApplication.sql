
CREATE PROCEDURE WithdrawApplication
    @app_id INT, @student_id INT
AS
BEGIN
    IF (SELECT COUNT(*) FROM Application
        WHERE app_id = @app_id AND student_id = @student_id AND status = 'Pending') = 0
    BEGIN
        PRINT 'Cannot withdraw application. It was not found or is no longer pending.';
    END
    ELSE
    BEGIN
        UPDATE Application
        SET status = 'Withdrawn'
        WHERE app_id = @app_id AND student_id = @student_id;
        PRINT 'Application withdrawn successfully.';
    END
END;

GO

