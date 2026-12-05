
CREATE PROCEDURE DecideApplication
    @app_id INT,
    @status VARCHAR(20)
AS
BEGIN
    DECLARE @opp_id INT, @student_id INT;

    SELECT @opp_id = opp_id, @student_id = student_id
    FROM Application
    WHERE app_id = @app_id;

    IF @opp_id IS NULL
    BEGIN
        PRINT 'Application not found.';
        RETURN;
    END;

    IF @status = 'Accepted'
       AND dbo.GetRemainingCapacity(@opp_id) <= 0
    BEGIN
        PRINT 'Cannot accept application. The opportunity is full.';
        RETURN;
    END;

    IF @status = 'Accepted'
       AND EXISTS (
            SELECT 1
            FROM Thesis_Topic
            WHERE opp_id = @opp_id
       )
       AND dbo.HasAcceptedThesis(@student_id) = 1
    BEGIN
        PRINT 'Cannot accept application. The student already has an accepted thesis.';
        RETURN;
    END;

    UPDATE Application
    SET status = @status, decision_date = CURRENT_TIMESTAMP
    WHERE app_id = @app_id;
    
    SELECT 'Application decision recorded successfully' AS Message;
END;

GO

