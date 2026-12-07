

CREATE PROCEDURE dbo.SubmitApplication
    @student_id INT, @opp_id INT, @info VARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;

    IF (SELECT COUNT(*) FROM Opportunity WHERE opp_id = @opp_id AND status = 'Open') = 0
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Cannot submit application. Opportunity is not open.' AS Message;
    END
    ELSE IF (SELECT COUNT(*) FROM Application WHERE student_id = @student_id AND opp_id = @opp_id) > 0
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Cannot submit application. You have already applied for this opportunity.' AS Message;
    END
    ELSE IF @opp_id NOT IN (SELECT opp_id FROM dbo.ViewEligibleOpportunities(@student_id))
    BEGIN
        SELECT CAST(0 AS bit) AS Success, 'Cannot submit application. You are not eligible for this opportunity. Check the opportunity requirements (program, prerequisite courses, and skills).' AS Message;
    END
    ELSE
    BEGIN
        INSERT INTO Application (student_id, opp_id, app_date, status, info)
        VALUES (@student_id, @opp_id, GETDATE(), 'Pending', @info);
        SELECT CAST(1 AS bit) AS Success, 'Application submitted successfully.' AS Message;
    END
END;

GO

